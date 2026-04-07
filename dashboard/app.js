// Configuración de Chart.js por defecto para modo oscuro
Chart.defaults.color = '#8a93b2';
Chart.defaults.font.family = "'JetBrains Mono', monospace";

document.addEventListener('DOMContentLoaded', () => {

    // ==========================================
    // 0. MULTILINGUAL (i18n) ENGINE & CONFIG
    // ==========================================
    const langDict = {
        "CORE": "NÚCLEO", "Overview": "Vista Principal", "Console Live": "Terminal Activa",
        "TASKS & AGENTS": "TAREAS Y AGENTES", "Workspaces": "Espacios", "Job Queue": "Línea de Trabajos", "Agents": "Agentes",
        "SYSTEM": "SISTEMA", "Plugins & API": "Conectores y API", "Engine Config": "Config. del Motor",
        "System Status": "Estado del Sistema", "Gateway:": "Puerta:", "Model:": "Modelo:", "Remote Link:": "Conexión:", "ONLINE": "EN LÍNEA",
        "Deploy": "Desplegar", "Active Sessions": "Sesiones Activas", "Tokens Processed": "Tokens Procesados", "Inference Speed": "Velocidad Inferencia",
        "Live Network & Inference Load": "Carga de Red e Inferencia", "Live": "En Vivo",
        "Active Plugins": "Plugins Activos", "Recent Operations": "Operaciones Recientes", "Listening": "Escuchando",
        "Connected": "Conectado", "All tasks — table view with filters": "Todas las tareas — vista en tabla",
        "My Tasks": "Mis Tareas", "All Tasks": "Todas", "Add": "Añadir",
        "All Workspaces": "Todos los Espacios", "All Assignees": "Todos", "All Statuses": "Todos", "All Priorities": "Todas",
        "TITLE": "TÍTULO", "WORKSPACE": "ESPACIO", "ASSIGNEE": "ASIGNADO", "STATUS": "ESTADO", "PRIORITY": "PRIORIDAD",
        "Internal Agents": "Agentes Internos", "System prompt presets and specialized sub-agents.": "Definiciones y submódulos especializados IAs.",
        "View and manage isolated memory contexts here.": "Gestiona contextos de memoria aislados aquí.",
        "Current Model": "Modelo Actual", "Context Strategy": "Estrategia Contexto", "Temperature Control": "Temperatura",
        "Activity": "Actividad", "Backlog": "Atrasados", "Board": "Tablero", "Tasks": "Tareas", "Projects": "Proyectos",
        "Dynamic Monitoring": "Monitoreo Dinámico", "Dynamic Insights": "Perspectivas Dinámicas",
        "Real-time intelligence via parallel sub-agent spawning": "Inteligencia en tiempo real vía sub-agentes paralelos",
        "GitHub Registry": "Registro de GitHub", "Social Sentiment": "Sentimiento Social", "PolyMarkets": "Mercados Predictivos", "Node Health": "Estado del Nodo",
        "Stars:": "Estrellas:", "Open Issues:": "Problemas:", "Commits (24h):": "Cambios (24h):",
        "Mentions:": "Menciones:", "Sentiment:": "Sentimiento:", "Volume:": "Volumen:", "Trending:": "Tendencia:",
        "Sub-agent Orchestration": "Orquestación de Sub-agentes", "4 Agents Online": "4 Agentes Activos",
        "Full Activity Log": "Registro de Actividad Completo", "Chronological journal of operations and state changes.": "Diario cronológico de operaciones y cambios de estado.",
        "Specialized in translation and i18n logic.": "Especializado en traducción y lógica i18n.",
        "Autonomous coding and refactoring unit.": "Unidad autónoma de código y refactorización.",
        "Main neural engine logic and memory mapping context.": "Lógica principal del motor y mapeo de memoria.",
        "Sensor fusion and spatial point-cloud processing.": "Fusión de sensores y nube de puntos espacial.",
        "Invoke": "Invocar", "tasks": "tareas", "open": "ABIERTO", "done": "LISTO", "working": "EN PROCESO", "high": "ALTA", "medium": "MEDIA", "low": "BAJA"
    };

    let currentLang = 'en';

    function translate(text) {
        if (currentLang === 'es' && langDict[text]) return langDict[text];
        if (currentLang === 'es' && langDict[text.toLowerCase()]) return langDict[text.toLowerCase()];
        return text;
    }

    // ==========================================
    // 1. CHAT & NETWORK LOAD CHART (Chart.js)
    // ==========================================
    const ctx = document.getElementById('mainLoadChart').getContext('2d');

    // Crear gradiente para la línea principal
    const gradientLine = ctx.createLinearGradient(0, 0, 0, 400);
    gradientLine.addColorStop(0, 'rgba(0, 243, 255, 0.8)');
    gradientLine.addColorStop(1, 'rgba(0, 243, 255, 0.1)');

    const gradientFill = ctx.createLinearGradient(0, 0, 0, 400);
    gradientFill.addColorStop(0, 'rgba(0, 243, 255, 0.3)');
    gradientFill.addColorStop(1, 'rgba(0, 243, 255, 0.0)');

    // Datos iniciales
    const initialData = Array.from({ length: 20 }, () => Math.floor(Math.random() * 50) + 10);
    const labels = Array.from({ length: 20 }, (_, i) => {
        let d = new Date();
        d.setSeconds(d.getSeconds() - (20 - i) * 2);
        return d.toLocaleTimeString([], { hour12: false, second: '2-digit', minute: '2-digit' });
    });

    const loadChart = new Chart(ctx, {
        type: 'line',
        data: {
            labels: labels,
            datasets: [{
                label: 'Tokens / Sec',
                data: initialData,
                borderColor: '#00f3ff',
                backgroundColor: gradientFill,
                borderWidth: 2,
                pointBackgroundColor: '#00f3ff',
                pointBorderColor: '#000',
                pointBorderWidth: 2,
                pointRadius: 3,
                pointHoverRadius: 6,
                fill: true,
                tension: 0.4 // Curva suave
            }]
        },
        options: {
            responsive: true,
            maintainAspectRatio: false,
            plugins: {
                legend: { display: false },
                tooltip: {
                    backgroundColor: 'rgba(12, 12, 20, 0.9)',
                    titleColor: '#00f3ff',
                    bodyColor: '#fff',
                    borderColor: 'rgba(0, 243, 255, 0.3)',
                    borderWidth: 1,
                    displayColors: false,
                    padding: 10,
                    cornerRadius: 8
                }
            },
            scales: {
                y: {
                    beginAtZero: true,
                    max: 100,
                    grid: { color: 'rgba(255, 255, 255, 0.05)' },
                    border: { display: false }
                },
                x: {
                    grid: { display: false },
                    border: { display: false },
                    ticks: { maxTicksLimit: 8 }
                }
            },
            animation: {
                duration: 0 // Animación manejada paso a paso para no saltar
            }
        }
    });

    // Simular tiempo real en el gráfico
    // The chart update logic is now handled by the WebSocket event below.


    // ==========================================
    // 2. TERMINAL LOGS INJECTOR
    // ==========================================
    const logsContainer = document.getElementById('terminal-logs');

    const mockLogs = [
        { level: 'sys', msg: 'System gateway initialized strictly on wg0.' },
        { level: 'info', msg: 'New incoming connection from 192.168.1.42.' },
        { level: 'info', msg: 'Context loaded for session #94X.' },
        { level: 'warn', msg: 'High latency detected on Telegram webhook API.' },
        { level: 'sys', msg: 'Model Qwen3.5:27b fully loaded into VRAM (22.1 GB).' },
        { level: 'info', msg: 'LLM generated 402 tokens in 8.3s.' },
        { level: 'info', msg: 'Reclaimed 2 idle sessions.' }
    ];

    function createLogLine(logObj) {
        const div = document.createElement('div');
        div.className = 'log-entry';

        const now = new Date();
        const timeStr = now.toLocaleTimeString([], { hour12: false, second: '2-digit', minute: '2-digit' });

        div.innerHTML = `
            <span class="log-time">[${timeStr}]</span>
            <span class="log-level-${logObj.level}">[${logObj.level.toUpperCase()}]</span> 
            ${logObj.msg}
        `;
        return div;
    }

    // Inicializar algunos logs
    for (let i = 0; i < 4; i++) {
        if (logsContainer) logsContainer.appendChild(createLogLine(mockLogs[i]));
    }

    // ==========================================
    // 3. WEBSOCKET REAL-TIME CONNECTION
    // ==========================================
    const tokenDisplay = document.getElementById('total-tokens');
    const activeSessionsDisplay = document.getElementById('active-sessions');

    let socket;
    try {
        socket = new WebSocket('ws://127.0.0.1:18791');

        socket.onmessage = (event) => {
            const msg = JSON.parse(event.data);

            if (msg.type === 'stats') {
                // Update specific text nodes
                if (tokenDisplay) tokenDisplay.innerText = msg.data.totalTokensM;
                if (activeSessionsDisplay) activeSessionsDisplay.innerText = msg.data.activeSessions;

                const currentTps = msg.data.tokensSec;
                const tokensSecDisplay = document.getElementById('tokens-sec');
                if (tokensSecDisplay) tokensSecDisplay.innerText = currentTps;

                // Update Chart
                const now = new Date();
                const timeStr = now.toLocaleTimeString([], { hour12: false, second: '2-digit', minute: '2-digit' });
                loadChart.data.labels.push(timeStr);
                loadChart.data.datasets[0].data.push(currentTps);

                if (loadChart.data.labels.length > 20) {
                    loadChart.data.labels.shift();
                    loadChart.data.datasets[0].data.shift();
                }
                loadChart.update('none');
            }

            if (msg.type === 'log') {
                if (window.setClawState) window.setClawState('thinking');
                // Determine log level color from bracket prefix e.g. [INFO]
                let level = 'info';
                if (msg.data.includes('[WARN]')) level = 'warn';
                if (msg.data.includes('[SYS]')) level = 'sys';

                const safeMsg = msg.data.replace(/\[.*?\] ?/, '');
                if (logsContainer) {
                    logsContainer.appendChild(createLogLine({ level, msg: safeMsg }));

                    if (logsContainer.children.length > 8) {
                        logsContainer.removeChild(logsContainer.firstChild);
                    }
                }
            }

            if (msg.type === 'jobs') {
                msg.data.forEach(job => dummyJobs.push(job));
                populateFilters();
                renderJobQueue();
            }

            if (msg.type === 'dynamic_metrics') {
                const d = msg.data;
                // GitHub
                if (document.getElementById('github-stars')) document.getElementById('github-stars').innerText = d.github.stars.toLocaleString();
                if (document.getElementById('github-issues')) document.getElementById('github-issues').innerText = d.github.issues;
                if (document.getElementById('github-commits')) document.getElementById('github-commits').innerText = d.github.commits;

                // Twitter
                if (document.getElementById('twitter-mentions')) document.getElementById('twitter-mentions').innerText = d.twitter.mentions;
                if (document.getElementById('twitter-sentiment')) {
                    const sent = document.getElementById('twitter-sentiment');
                    sent.innerText = d.twitter.sentiment;
                    sent.className = d.twitter.sentiment === 'Surging' ? 'value text-yellow' : 'value text-green';
                }

                // Markets
                if (document.getElementById('market-volume')) document.getElementById('market-volume').innerText = d.markets.volume;
                if (document.getElementById('market-trend')) document.getElementById('market-trend').innerText = d.markets.trend;

                // System
                if (document.getElementById('cpu-bar')) document.getElementById('cpu-bar').style.width = d.system.cpu + '%';
                if (document.getElementById('cpu-val')) document.getElementById('cpu-val').innerText = d.system.cpu + '%';
                if (document.getElementById('mem-bar')) document.getElementById('mem-bar').style.width = d.system.mem + '%';
                if (document.getElementById('mem-val')) document.getElementById('mem-val').innerText = d.system.mem + '%';
            }

            if (msg.type === 'subagent_event') {
                const { agent, action, timestamp } = msg.data;
                const dynamicLogs = document.getElementById('dynamic-logs');
                if (dynamicLogs) {
                    const log = document.createElement('div');
                    log.className = 'log-entry';
                    log.innerHTML = `<span class="log-time">[${timestamp}]</span> <span class="log-level-sys">[AGENT]</span> <span style="color:var(--neon-cyan)">${agent}:</span> ${action}`;
                    dynamicLogs.insertBefore(log, dynamicLogs.firstChild);
                    if (dynamicLogs.children.length > 10) dynamicLogs.removeChild(dynamicLogs.lastChild);

                    // Update status in card
                    const cards = document.querySelectorAll('.dynamic-card');
                    cards.forEach(card => {
                        if (card.innerText.includes(agent)) {
                            const statusEl = card.querySelector('.agent-status');
                            if (statusEl) {
                                let badgeClass = action === 'IDLE' ? 'status-pulse' : 'status-activity';
                                statusEl.innerHTML = `<span class="${badgeClass}"></span> Agent ${agent}: ${action}`;
                            }
                        }
                    });
                }
            }

            if (msg.type === 'mission_control_init') {
                const { tasks, pipeline, calendar, memories, agents } = msg.data;

                // 1. Render Kanban
                const colTodo = document.querySelector('#col-todo .card-stack');
                const colWorking = document.querySelector('#col-working .card-stack');
                const colDone = document.querySelector('#col-done .card-stack');
                if (colTodo && colWorking && colDone) {
                    colTodo.innerHTML = ''; colWorking.innerHTML = ''; colDone.innerHTML = '';
                    tasks.forEach(task => {
                        const card = document.createElement('div');
                        card.className = `task-card priority-${task.priority}`;
                        card.innerHTML = `
                            <div class="task-title">${task.title}</div>
                            <div class="task-meta">
                                <span><i class="ph ph-user"></i> ${task.assignee}</span>
                                <span><i class="ph ph-briefcase"></i> ${task.workspace}</span>
                            </div>
                        `;

                        if (task.status === 'open') colTodo.appendChild(card);
                        else if (task.status === 'working') colWorking.appendChild(card);
                        else colDone.appendChild(card);
                    });
                    document.querySelector('#col-todo .count').innerText = colTodo.children.length;
                    document.querySelector('#col-working .count').innerText = colWorking.children.length;
                    document.querySelector('#col-done .count').innerText = colDone.children.length;
                }

                // 2. Render Pipeline
                document.querySelectorAll('.stage-items').forEach(s => s.innerHTML = '');
                pipeline.forEach(item => {
                    const stageEl = document.querySelector(`.stage[data-stage="${item.stage}"] .stage-items`);
                    if (stageEl) {
                        const div = document.createElement('div');
                        div.className = 'pipeline-item glass-panel';
                        div.innerHTML = `<div class="item-title">${item.title}</div><div class="item-author">By ${item.author}</div>`;
                        stageEl.appendChild(div);
                    }

                });

                // 3. Render Memories
                const memoryGrid = document.getElementById('memory-grid');
                if (memoryGrid) {
                    memoryGrid.innerHTML = '';
                    memories.forEach(mem => {
                        const card = document.createElement('div');
                        card.className = 'memory-card';
                        card.innerHTML = `
                            <i class="ph ph-file-text memory-icon"></i>
                            <div class="memory-info">
                                <h3 style="color: var(--text-main); font-size: 0.95rem;">${mem.name.length > 25 ? mem.name.substring(0, 22) + '...' : mem.name}</h3>
                                <p style="margin-top: 4px;">${new Date(mem.date).toLocaleDateString()} • ${(mem.size / 1024).toFixed(1)} KB</p>
                            </div>
                        `;
                        memoryGrid.appendChild(card);
                    });
                }

                // 4. Render Calendar
                const calendarDays = document.getElementById('calendar-days');
                if (calendarDays) {
                    calendarDays.innerHTML = '';
                    // 2026-03-01 is Sunday (index 0)
                    for (let i = 1; i <= 31; i++) {
                        const dayCell = document.createElement('div');
                        dayCell.className = 'day-cell';
                        if (i === new Date().getDate() && new Date().getMonth() === 2) dayCell.classList.add('today');

                        dayCell.innerHTML = `<span class="day-number">${i}</span>`;

                        calendar.forEach(event => {
                            if (event.day === i) {
                                const item = document.createElement('div');
                                item.className = 'calendar-item';
                                item.innerText = `${event.time} ${event.title}`;
                                dayCell.appendChild(item);
                            }
                        });
                        calendarDays.appendChild(dayCell);
                    }
                }

                // 5. Render Team (Categorized)

                const agentGrid = document.getElementById('agent-grid');
                if (agentGrid) {
                    agentGrid.innerHTML = '';
                    agents.forEach(agent => {
                        const card = document.createElement('div');
                        card.className = 'glass-panel';
                        card.style = 'padding: 1.5rem; display: flex; flex-direction: column; gap: 1rem; position: relative; transition: all 0.3s ease;';
                        const isMain = agent.id === 'main';
                        card.innerHTML = `
                            <div style="display: flex; justify-content: space-between; align-items: flex-start;">
                                <div class="avatar" style="width: 50px; height: 50px; background: ${isMain ? 'rgba(0,243,255,0.1)' : 'rgba(255,255,255,0.05)'};">
                                    <i class="ph ${isMain ? 'ph-code' : 'ph-robot'}" style="color: ${isMain ? 'var(--neon-cyan)' : 'var(--text-muted)'};"></i>
                                </div>
                                <span class="badge-status status-done" style="border-radius: 4px; padding: 2px 8px; font-size: 0.65rem;">${agent.role || 'Agent'}</span>
                            </div>
                            <div>
                                <h3 style="font-size: 1.1rem; color: var(--text-main);">${agent.id}</h3>
                                <p style="font-size: 0.8rem; color: var(--text-muted); margin-top: 4px;">${agent.workspace ? 'Workspace: ' + agent.workspace.split('\\').pop() : 'Mission Control'}</p>
                            </div>
                            <button class="action-btn" style="padding: 10px; justify-content: center; font-size: 0.85rem; margin-top: auto;">Invoke ${agent.id}</button>
                        `;
                        agentGrid.appendChild(card);
                    });
                }
            }
        };


        socket.onerror = (error) => {
            console.error('WebSocket Error: ', error);
        };
    } catch (e) {
        console.error("Failed connecting to isolated websocket", e);
    }

    // ==========================================
    // 4. SIDEBAR NAVIGATION
    // ==========================================
    const navItems = document.querySelectorAll('.nav-item[data-target]');
    const viewSections = document.querySelectorAll('.view-section');

    navItems.forEach(item => {
        item.addEventListener('click', (e) => {
            e.preventDefault();

            // Remove active from all nav items
            navItems.forEach(nav => nav.classList.remove('active'));
            // Add active to clicked
            item.classList.add('active');

            // Hide all views
            viewSections.forEach(view => {
                view.classList.remove('active');
                view.style.display = 'none'; // Ensure physical hide
            });

            // Show target view
            const targetId = item.getAttribute('data-target');
            if (targetId) {
                const targetView = document.getElementById(targetId);
                if (targetView) {
                    targetView.classList.add('active');
                    // Reset display based on view type
                    if (targetId === 'view-overview') targetView.style.display = 'grid';
                    else if (targetId === 'view-tasks') targetView.style.display = 'grid';
                    else if (targetId === 'view-pipeline') targetView.style.display = 'grid';
                    else targetView.style.display = 'flex';
                }
            }

        });
    });

    // ==========================================
    // 5. JOB QUEUE (BOARD) DUMMY DATA & LOGIC
    // ==========================================
    const jobQueueBody = document.getElementById('job-queue-body');
    const dummyJobs = [];

    let currentFilters = { workspace: 'all', assignee: 'all', status: 'all', priority: 'all', myTasks: false };

    function renderJobQueue() {
        if (!jobQueueBody) return;
        jobQueueBody.innerHTML = '';

        let filtered = dummyJobs.filter(job => {
            if (currentFilters.workspace !== 'all' && job.workspace !== currentFilters.workspace) return false;
            if (currentFilters.assignee !== 'all' && job.assignee !== currentFilters.assignee) return false;
            if (currentFilters.status !== 'all' && job.status !== currentFilters.status) return false;
            if (currentFilters.priority !== 'all' && job.priority !== currentFilters.priority) return false;
            if (currentFilters.myTasks && job.assignee !== "Tolch (Admin)") return false;
            return true;
        });

        filtered.forEach(job => {
            const tr = document.createElement('tr');
            tr.innerHTML = `
                <td style="font-weight: 600;">${job.title}</td>
                <td style="color: var(--text-muted);">${job.workspace}</td>
                <td style="color: var(--text-muted);">${job.assignee}</td>
                <td><span class="badge-status status-${job.status}">${translate(job.status).toUpperCase()}</span></td>
                <td><span class="badge-priority priority-${job.priority}">${translate(job.priority).toUpperCase()}</span></td>
            `;
            jobQueueBody.appendChild(tr);
        });

        const countBadge = document.getElementById('job-count');
        if (countBadge) countBadge.innerText = `${filtered.length} ${translate('tasks')}`;
    }

    function populateFilters() {
        ['workspace', 'assignee', 'status', 'priority'].forEach(key => {
            const select = document.getElementById(`filter-${key}`);
            if (!select) return;
            const uniqueVals = [...new Set(dummyJobs.map(j => j[key]))];

            const firstOption = select.options[0];
            select.innerHTML = '';
            select.appendChild(firstOption);

            uniqueVals.forEach(val => {
                const opt = document.createElement('option');
                opt.value = val;
                opt.innerText = val.charAt(0).toUpperCase() + val.slice(1);
                select.appendChild(opt);
            });

            select.addEventListener('change', (e) => {
                currentFilters[key] = e.target.value;
                renderJobQueue();
            });
        });
    }

    if (jobQueueBody) {
        populateFilters();
        renderJobQueue();

        const btnMyTasks = document.getElementById('btn-my-tasks');
        const btnAllTasks = document.getElementById('btn-all-tasks');

        if (btnMyTasks && btnAllTasks) {
            btnMyTasks.addEventListener('click', () => {
                currentFilters.myTasks = true;
                btnMyTasks.classList.add('active');
                btnAllTasks.classList.remove('active');
                btnMyTasks.style.background = 'var(--neon-cyan)'; btnMyTasks.style.color = '#000';
                btnAllTasks.style.background = 'transparent'; btnAllTasks.style.color = 'var(--text-main)';
                renderJobQueue();
            });
            btnAllTasks.addEventListener('click', () => {
                currentFilters.myTasks = false;
                btnAllTasks.classList.add('active');
                btnMyTasks.classList.remove('active');
                btnAllTasks.style.background = 'var(--neon-cyan)'; btnAllTasks.style.color = '#000';
                btnMyTasks.style.background = 'transparent'; btnMyTasks.style.color = 'var(--text-main)';
                renderJobQueue();
            });
        }
    }

    // ==========================================
    // 6. ACTION BUTTONS & INTERACTIVITY
    // ==========================================

    // Notifications Button
    const notifBtn = document.querySelector('.ph-bell-ringing')?.closest('button');
    if (notifBtn) {
        notifBtn.addEventListener('click', () => {
            alert('System Notifications:\n- Model Qwen3.5:27b loaded successfully.\n- 3 new unauthorized access attempts blocked.\n- Vector DB sync completed.');
            const badge = notifBtn.querySelector('.badge');
            if (badge) badge.style.display = 'none'; // clear badge
        });
    }

    // Deploy Button
    const deployBtn = document.querySelector('.primary-glow');
    if (deployBtn) {
        deployBtn.addEventListener('click', () => {
            if (window.setClawState) window.setClawState('thinking');
            const originalText = deployBtn.innerHTML;
            deployBtn.innerHTML = '<i class="ph ph-spinner ph-spin"></i> Deploying...';
            deployBtn.style.pointerEvents = 'none';

            setTimeout(() => {
                if (window.setClawState) window.setClawState('happy');
                deployBtn.innerHTML = '<i class="ph ph-check-circle"></i> Deployed';
                deployBtn.style.background = 'var(--neon-green)';
                deployBtn.style.color = '#000';
                deployBtn.style.borderColor = 'var(--neon-green)';
                deployBtn.style.boxShadow = '0 0 15px rgba(0, 255, 136, 0.4)';

                setTimeout(() => {
                    deployBtn.innerHTML = originalText;
                    deployBtn.style = ''; // reset to css class
                }, 3000);
            }, 1500);
        });
    }

    // Search Bar
    const searchInput = document.querySelector('.search-bar input');
    if (searchInput) {
        searchInput.addEventListener('input', () => {
            if (window.setClawState) window.setClawState('thinking');
        });
        searchInput.addEventListener('keypress', (e) => {
            if (e.key === 'Enter') {
                const query = searchInput.value;
                if (query.trim() !== '') {
                    alert(`Querying logs and traces for: "${query}"...\n(Search module not attached to DB yet)`);
                    searchInput.value = '';
                }
            }
        });
    }

    // Chart Time Filters (Live, 1h, 24h)
    const chartBtns = document.querySelectorAll('.mini-btn');
    chartBtns.forEach(btn => {
        btn.addEventListener('click', () => {
            chartBtns.forEach(b => b.classList.remove('active'));
            btn.classList.add('active');

            // Just visual feedback for now
            console.log(`Changed chart timeframe to: ${btn.innerText}`);
        });
    });

    // Plugin Config Buttons
    const configBtns = document.querySelectorAll('#view-plugins .action-btn');
    configBtns.forEach(btn => {
        btn.addEventListener('click', (e) => {
            const pluginCard = e.target.closest('.glass-panel');
            const pluginName = pluginCard.querySelector('h3').innerText;
            alert(`Opening configuration panel for: ${pluginName}\n(Config modal component pending)`);
        });
    });

    // ==========================================
    // 8. CLAWDBOT AVATAR LOGIC
    // ==========================================
    const clawFace = document.getElementById('clawFace');
    const clawStatusText = document.getElementById('clawStatusText');

    let clawStateTimeout;

    // Window global para poder llamarlo
    window.setClawState = function (state) {
        if (!clawFace) return;

        // Remove existing state classes
        clawFace.classList.remove('idle', 'thinking', 'happy', 'sleeping');
        clawFace.classList.add(state);

        let stateText = {
            'idle': 'Watching...',
            'thinking': 'Processing',
            'happy': 'Task Done!',
            'sleeping': 'Asleep zZz'
        };

        if (clawStatusText) {
            clawStatusText.innerText = stateText[state] || state;
        }

        // Reset sleep timer
        clearTimeout(clawStateTimeout);

        if (state !== 'sleeping') {
            clawStateTimeout = setTimeout(() => {
                setClawState('idle'); // go back to idle first
                clawStateTimeout = setTimeout(() => setClawState('sleeping'), 8000); // then sleep after 8s
            }, 3000);
        }
    }

    // Initialize asleep, wait a moment then wake up
    setTimeout(() => {
        if (window.setClawState) window.setClawState('idle');
    }, 1000);

    // ==========================================
    // 9. MULTILINGUAL (i18n) ENGINE & WALKTHROUGH
    // ==========================================
    const textNodes = [];
    const walkDOM = (node) => {
        if (node.nodeType === 3) {
            const text = node.nodeValue.trim();
            if (text.length > 0) textNodes.push({ node, original: text });
        } else if (node.nodeType === 1 && node.nodeName !== "SCRIPT" && node.nodeName !== "STYLE") {
            for (let i = 0; i < node.childNodes.length; i++) walkDOM(node.childNodes[i]);
        }
    };
    walkDOM(document.body);

    const langBtn = document.getElementById('btn-lang');
    if (langBtn) {
        langBtn.addEventListener('click', () => {
            currentLang = currentLang === 'en' ? 'es' : 'en';
            langBtn.innerText = currentLang === 'en' ? 'ES' : 'EN';

            textNodes.forEach(item => {
                const translationKey = item.original;
                if (currentLang === 'es' && langDict[translationKey]) {
                    item.node.nodeValue = item.original.replace(translationKey, langDict[translationKey]);
                } else if (currentLang === 'en') {
                    item.node.nodeValue = item.original;
                }
            });

            if (typeof renderJobQueue === 'function') setTimeout(renderJobQueue, 10);
        });
    }

});
