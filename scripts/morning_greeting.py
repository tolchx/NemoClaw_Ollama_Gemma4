import requests
import xml.etree.ElementTree as ET
import datetime
import os
import json

# RSS Feeds for news in Spanish
NEWS_FEEDS = [
    {"name": "BBC Mundo", "url": "https://www.bbc.com/mundo/index.xml"},
    {"name": "El País", "url": "https://feeds.elpais.com/mrss-s/pages/ep/site/elpais.com/portada"}
]

OLLAMA_URL = "http://127.0.0.1:11434/api/generate"
MODEL_NAME = "qwen2.5-coder:32b"

def fetch_top_news():
    raw_news = []
    for feed in NEWS_FEEDS:
        try:
            response = requests.get(feed["url"], timeout=10)
            if response.status_code == 200:
                root = ET.fromstring(response.content)
                items = root.findall(".//item")
                for item in items[:5]:
                    title = item.find("title").text
                    raw_news.append(f"[{feed['name']}] {title}")
        except Exception as e:
            print(f"Error fetching {feed['name']}: {e}")
    return raw_news

def get_ai_summary(news_list):
    if not news_list:
        return None
        
    news_text = "\n".join(news_list)
    prompt = f"""
Actúa como un asistente personal inteligente. Hoy es {datetime.datetime.now().strftime('%A, %d de %B de %Y')}.
Genera un saludo matutino cálido en español y resume estas noticias de forma conversacional.
Noticias:
{news_text}
"""
    
    try:
        # Increased timeout for large models
        response = requests.post(OLLAMA_URL, json={
            "model": MODEL_NAME,
            "prompt": prompt,
            "stream": False
        }, timeout=120) 
        
        if response.status_code == 200:
            return response.json().get("response", "").strip()
    except Exception as e:
        print(f"Ollama timeout or error: {e}. Falling back to plain text.")
    return None

def generate_greeting_plain(news):
    now = datetime.datetime.now()
    greeting = f"¡Buenos días! Hoy es {now.strftime('%d/%m/%Y')}.\n\n"
    if news:
        greeting += "Noticias de hoy:\n" + "\n".join(news[:6])
    else:
        greeting += "No se pudieron cargar las noticias hoy."
    greeting += "\n\n¡Que tengas un excelente día!"
    return greeting

if __name__ == "__main__":
    news = fetch_top_news()
    content = get_ai_summary(news)
    
    if not content:
        content = generate_greeting_plain(news)
        
    output_path = os.path.join(os.path.dirname(__file__), "last_greeting.txt")
    with open(output_path, "w", encoding="utf-8") as f:
        f.write(content)
    
    # We print it so PowerShell can see it if needed
    print(content)
