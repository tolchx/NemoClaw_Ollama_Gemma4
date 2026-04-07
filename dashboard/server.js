const http = require('http');
const WebSocket = require('ws');
const fs = require('fs');
const path = require('path');
const { spawn } = require('child_process');

function loadDotEnvIfPresent(envPath) {
    if (!fs.existsSync(envPath)) return;
    const raw = fs.readFileSync(envPath, 'utf8');
    for (const line of raw.split(/\r?\n/)) {
        const t = (line || '').trim();
        if (!t || t.startsWith('#')) continue;
        const m = t.match(/^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)\s*$/);
        if (!m) continue;
        const key = m[1];
        let val = (m[2] || '').trim();
        if ((val.startsWith('"') && val.endsWith('"')) || (val.startsWith("'") && val.endsWith("'"))) {
            val = val.slice(1, -1);
        }
        if (!process.env[key]) process.env[key] = val;
    }
}

loadDotEnvIfPresent(path.join(__dirname, '..', '.env'));

const DATA_PATH = path.join('C:', 'Users', 'openclaw_local', '.openclaw', 'mission_control_data.json');
const SESSIONS_DIR = path.join('C:', 'Users', 'openclaw_local', '.openclaw', 'agents', 'main', 'sessions');

// Initialize dummy state if file doesn't exist
let missionData = {
    tasks: [
        { id: 1, title: "Upgrade Dashboard UI", assignee: "TolchClaw", status: "working", priority: "high", workspace: "OpenClaw_User" },
        { id: 2, title: "Verify R2 Migration", assignee: "Tolch", status: "open", priority: "medium", workspace: "Cloud_Infra" },
        { id: 3, title: "Security Audit: Lidar API", assignee: "Security Agent", status: "open", priority: "high", workspace: "System_Core" },
        { id: 4, title: "Fix CSS Overflow: Kanban", assignee: "TolchClaw", status: "done", priority: "low", workspace: "Dashboard" }
    ],
    pipeline: [
        { id: 101, title: "OpenClaw Architecture Deep-Dive", stage: "scripts", author: "Tolch", date: "2026-03-09" },
        { id: 102, title: "Neural Link Integration Theory", stage: "ideas", author: "Specialist", date: "2026-03-08" },
        { id: 103, title: "Mission Control Poster Design", stage: "media", author: "Designer", date: "2026-03-09" }
    ],
    calendar: [
        { id: 201, title: "Daily Log Cleanup", time: "05:00 AM", type: "cron", status: "scheduled", day: 10 },
        { id: 202, title: "Weekly Sync: All Agents", time: "10:00 AM", type: "meeting", status: "scheduled", day: 15 },
        { id: 203, title: "System Maintenance Trace", time: "03:00 PM", type: "sys", status: "done", day: 8 }
    ]
};


function loadMissionData() {
    if (fs.existsSync(DATA_PATH)) {
        try { missionData = JSON.parse(fs.readFileSync(DATA_PATH, 'utf8')); } catch (e) { }
    }
}
function saveMissionData() {
    fs.writeFileSync(DATA_PATH, JSON.stringify(missionData, null, 2));
}

loadMissionData();


// 1. Crear Servidor HTTP Básico para servir HTML, CSS y JS
const server = http.createServer((req, res) => {
    const urlPath = req.url === '/' ? 'index.html' : (req.url.startsWith('/') ? req.url.substring(1) : req.url);
    const filePath = path.join(__dirname, urlPath);

    const extname = String(path.extname(filePath)).toLowerCase();
    const mimeTypes = {
        '.html': 'text/html',
        '.js': 'text/javascript',
        '.css': 'text/css',
        '.json': 'application/json',
        '.png': 'image/png',
        '.jpg': 'image/jpg',
        '.gif': 'image/gif',
        '.svg': 'image/svg+xml',
        '.ico': 'image/x-icon',
    };

    const contentType = mimeTypes[extname] || 'application/octet-stream';

    fs.readFile(filePath, function (error, content) {
        if (error) {
            if (error.code == 'ENOENT') {
                res.writeHead(404);
                res.end("404 NO ENCONTRADO \n");
            } else {
                res.writeHead(500);
                res.end('Aviso de error interno del servidor: ' + error.code + ' ..\n');
            }
        } else {
            res.writeHead(200, { 'Content-Type': contentType });
            res.end(content, 'utf-8');
        }
    });
});

// 2. Anexar Socket al Servidor HTTP
const wss = new WebSocket.Server({ server });

let totalTokens = 1240000;
let activeSessions = 1;

let currentJobs = [];

// Broadcast messages to all connected clients
function broadcastLog(logEntry) {
    wss.clients.forEach(client => {
        if (client.readyState === WebSocket.OPEN) {
            client.send(JSON.stringify({ type: 'log', data: logEntry }));
        }
    });
}

// 3. Connect to Real OpenClaw Logs via Child Process with Auto-Reconnect
function connectLogTailer() {
    // console.log("-> Attempting to start OpenClaw log tailer...");
    const gatewayToken = process.env.OPENCLAW_GATEWAY_TOKEN;
    const args = ['logs', '--json', '--url', 'ws://127.0.0.1:18789'];
    if (gatewayToken) args.push('--token', gatewayToken);
    args.push('--follow', '--max-bytes', '100000');
    const logTailer = spawn('openclaw', args, { shell: true });

    logTailer.stdout.on('data', (data) => {
        const rawData = data.toString();
        const lines = rawData.split('\n');
        for (let line of lines) {
            line = line.trim();
            if (!line.startsWith('{')) continue;
            try {
                const parsed = JSON.parse(line);
                if (parsed.type === 'log') {
                    const level = (parsed.level || 'info').toUpperCase();
                    let safeMsg = typeof parsed.message === 'string' ? parsed.message.replace(/[\u0000-\u001F]+/g, ' ') : JSON.stringify(parsed.message);
                    if (safeMsg.length > 150) safeMsg = safeMsg.substring(0, 150) + "...";
                    const logEntry = `[${level}] ${safeMsg}`;
                    broadcastLog(logEntry);
                }
            } catch (e) {
                // ignore malformed JSON chunk lines
            }
        }
    });

    let lastErrorTime = 0;
    logTailer.stderr.on('data', err => {
        const now = Date.now();
        if (now - lastErrorTime > 30000) { // Only log every 30 seconds
            // console.error(`[Log Tailer Warning] Disconnected or unable to reach Gateway.`);
            lastErrorTime = now;
        }
    });

    logTailer.on('close', code => {
        if (code !== 0) {
            // console.log(`[!] Log tailer process exited with code ${code}.`);
        }
        setTimeout(connectLogTailer, 5000);
    });
}

connectLogTailer();

function getMemories() {
    if (!fs.existsSync(SESSIONS_DIR)) return [];
    return fs.readdirSync(SESSIONS_DIR)
        .filter(f => f.endsWith('.jsonl'))
        .map(f => ({
            id: f,
            name: f.replace('.jsonl', ''),
            date: fs.statSync(path.join(SESSIONS_DIR, f)).mtime,
            size: fs.statSync(path.join(SESSIONS_DIR, f)).size
        }))
        .sort((a, b) => b.date - a.date)
        .slice(0, 15);
}

const AGENT_ROLES = {
    "main": "Commander",
    "glow": "Specialist",
    "planner-agent": "Developer",
    "architect-agent": "Developer",
    "tdd-agent": "Developer",
    "go-build-agent": "Developer",
    "build-fixer-agent": "Developer",
    "code-reviewer-agent": "Developer",
    "go-reviewer-agent": "Developer",
    "python-reviewer-agent": "Developer",
    "security-reviewer-agent": "Developer",
    "docs-agent": "Writer",
    "cleanup-agent": "Developer",
    "manager-agent": "Manager",
    "e2e-agent": "Developer",
    "database-agent": "Developer"
};




wss.on('connection', function connection(ws) {
    // console.log('Cliente dashboard conectado.');

    ws.send(JSON.stringify({ type: 'jobs', data: currentJobs }));

    // Simulation metrics for dynamically charting components (TPS, System, Subagents)
    const interval = setInterval(() => {
        activeSessions += Math.floor(Math.random() * 3) - 1;
        if (activeSessions < 3) activeSessions = 3;
        const currentTps = 20 + Math.floor(Math.random() * 20);
        totalTokens += currentTps;

        ws.send(JSON.stringify({
            type: 'stats',
            data: {
                activeSessions: activeSessions,
                tokensSec: currentTps,
                totalTokensM: (totalTokens / 1000000).toFixed(2)
            }
        }));

        // Dynamically monitor synthetic inputs while we don't have openclaw equivalents
        const dynamicMetrics = {
            github: {
                stars: 1420 + Math.floor(Math.random() * 10),
                issues: 20 + Math.floor(Math.random() * 5),
                commits: 10 + Math.floor(Math.random() * 4)
            },
            twitter: {
                mentions: 80 + Math.floor(Math.random() * 20),
                sentiment: Math.random() > 0.8 ? "Surging" : "Positive"
            },
            markets: {
                volume: (14.2 + (Math.random() * 0.5)).toFixed(1) + "M",
                trend: "Tech Merger"
            },
            system: {
                cpu: 30 + Math.floor(Math.random() * 40),
                mem: 60 + Math.floor(Math.random() * 10),
                disk: 15
            }
        };
        ws.send(JSON.stringify({ type: 'dynamic_metrics', data: dynamicMetrics }));

        if (Math.random() > 0.7) {
            const subagents = ["gh-scout", "bird-watcher", "trade-nexus", "sys-monitor"];
            const actions = ["FETCHING DATA", "PROCESSING", "WRITING TO DB", "IDLE"];
            const agent = subagents[Math.floor(Math.random() * subagents.length)];
            const action = actions[Math.floor(Math.random() * actions.length)];
            ws.send(JSON.stringify({
                type: 'subagent_event',
                data: { agent, action, timestamp: new Date().toLocaleTimeString() }
            }));
        }
    }, 1500);

    ws.on('close', () => {
        clearInterval(interval);
        // console.log('Cliente desconectado.');
    });

    // Send Mission Control Payload
    const configPath = "C:\\Users\\openclaw_local\\.openclaw\\openclaw.json";
    const payload = {
        type: 'mission_control_init',
        data: {
            tasks: missionData.tasks,
            pipeline: missionData.pipeline,
            calendar: missionData.calendar,
            memories: getMemories(),
            agents: []
        }
    };

    if (fs.existsSync(configPath)) {
        try {
            const rawContent = fs.readFileSync(configPath, 'utf8');
            // Strip UTF-8 BOM if present
            const cleanContent = rawContent.replace(/^\uFEFF/, '').trim();
            const config = JSON.parse(cleanContent);
            if (config.agents && config.agents.list) {
                payload.data.agents = config.agents.list.map(a => ({
                    ...a,
                    role: AGENT_ROLES[a.id] || "System"
                }));
                console.log(`[MC] Loaded ${payload.data.agents.length} agents from openclaw.json`);
            } else {
                console.warn("[MC] No agents.list found in openclaw.json");
            }
        } catch (e) {
            console.error("[MC] Error parsing openclaw.json:", e.message);
        }
    } else {
        console.error("[MC] openclaw.json NOT FOUND at:", configPath);
    }

    ws.send(JSON.stringify(payload));
});



// server.listen(18791, () => {
//     console.log("Servidor híbrido en ejecución!");
//     console.log("-> Interfaz Web (Dashboard): http://127.0.0.1:18791/");
//     console.log("-> WebSocket Realtime: ws://127.0.0.1:18791/");
// });
server.listen(18791);

