import urllib.request
import json

url = "https://generativelanguage.googleapis.com/v1beta/models?key=AIzaSyDq-biZziM0qSSC8VFQeb3JGEvWw2znPgg"
try:
    with urllib.request.urlopen(url) as response:
        data = json.loads(response.read().decode('utf-8'))
        for model in data.get('models', []):
            print(f"- {model['name']} ({', '.join(model.get('supportedGenerationMethods', []))})")
except Exception as e:
    print(f"Error: {e}")
