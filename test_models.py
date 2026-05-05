import urllib.request
import json
import time

api_key = "AIzaSyDq-biZziM0qSSC8VFQeb3JGEvWw2znPgg"
models = [
    "gemini-flash-latest",
    "gemini-2.0-flash",
    "gemini-flash-lite-latest",
    "gemini-2.0-flash-lite-001",
    "gemini-2.5-flash"
]

payload = {
    "system_instruction": {
        "parts": [{"text": "You are a health coach. Reply with valid JSON only. Schema: {'greeting_and_summary': '...', 'issues': []}"}]
    },
    "contents": [{"parts": [{"text": "Name: Kumar, Age: 19. Bad events: 5. Pitch: 42. Roll: 22. Analyze this."}]}],
    "generationConfig": {
        "temperature": 0.7,
        "responseMimeType": "application/json"
    }
}

for model in models:
    url = f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent?key={api_key}"
    req = urllib.request.Request(url, json.dumps(payload).encode('utf-8'), {'Content-Type': 'application/json'})
    print(f"Testing {model}...")
    try:
        with urllib.request.urlopen(req) as response:
            res_data = json.loads(response.read().decode('utf-8'))
            print(f"✅ Success for {model}!")
    except urllib.error.HTTPError as e:
        error_msg = e.read().decode('utf-8')
        print(f"❌ Failed for {model} - Code: {e.code}, Error: {error_msg}")
    except Exception as e:
        print(f"❌ Failed for {model} - {e}")
    time.sleep(1)
