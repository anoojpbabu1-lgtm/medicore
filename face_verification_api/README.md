# Medi Core Face Verification API

FastAPI + InsightFace (`buffalo_sc`) microservice for delivery partner face registration and pickup verification.

## Run Locally (Mac / Linux)

```bash
cd face_verification_api
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
uvicorn main:app --host 0.0.0.0 --port 8000
```

- Laptop Chrome calls: `http://127.0.0.1:8000`
- Mobile on same Wi-Fi: pass `--dart-define=FACE_API_URL=http://<YOUR_MAC_IP>:8000` when running `flutter run`

## Free Hosting (Hugging Face Spaces)

1. Create a new **Docker Space** on Hugging Face Spaces (port `7860` is already configured in `Dockerfile`).
2. Upload `Dockerfile`, `requirements.txt`, and `main.py`.
3. Pass `--dart-define=FACE_API_URL=https://<your-space>.hf.space` when building `medicore_delivery`.
