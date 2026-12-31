import json
from typing import List, Optional, Tuple

import cv2
import numpy as np
from fastapi import FastAPI, File, Form, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from insightface.app import FaceAnalysis

app = FastAPI(title="Medi Core Face Verification API", version="1.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Lightweight InsightFace model (buffalo_sc) for fast CPU inference
_face_app: Optional[FaceAnalysis] = None


def get_face_app() -> FaceAnalysis:
    global _face_app
    if _face_app is None:
        _face_app = FaceAnalysis(
            name="buffalo_sc",
            providers=["CPUExecutionProvider"],
        )
        _face_app.prepare(ctx_id=-1, det_size=(640, 640))
    return _face_app


def _decode_image(image_bytes: bytes) -> np.ndarray:
    if not image_bytes:
        raise HTTPException(status_code=400, detail="Uploaded image file is empty.")
    arr = np.frombuffer(image_bytes, dtype=np.uint8)
    img = cv2.imdecode(arr, cv2.IMREAD_COLOR)
    if img is None:
        try:
            import io
            from PIL import Image
            try:
                import pillow_heif
                pillow_heif.register_heif_opener()
            except ImportError:
                pass

            pil_img = Image.open(io.BytesIO(image_bytes)).convert("RGB")
            img = cv2.cvtColor(np.array(pil_img), cv2.COLOR_RGB2BGR)
        except Exception as exc:
            print(f"[FaceAPI] Image decode failed (bytes={len(image_bytes)}): {exc}")
            raise HTTPException(
                status_code=400,
                detail=f"Unsupported or corrupted image format ({exc}). Please upload a JPEG or PNG photo.",
            ) from exc
    return img


def _extract_single_face_embedding(img: np.ndarray) -> Tuple[np.ndarray, float]:
    face_app = get_face_app()
    faces = face_app.get(img)
    if not faces:
        raise HTTPException(
            status_code=422,
            detail="No face detected. Please look directly at the camera in good lighting.",
        )
    if len(faces) > 1:
        raise HTTPException(
            status_code=422,
            detail="Multiple faces detected. Only the delivery partner should be in frame.",
        )
    face = faces[0]
    emb = face.normed_embedding
    if emb is None:
        raise HTTPException(status_code=500, detail="Could not extract face embedding.")
    return emb.astype(np.float32), float(face.det_score)


@app.get("/")
def root() -> dict:
    return {
        "service": "Medi Core Face Verification API",
        "status": "running",
        "endpoints": ["/health", "/extract-embedding", "/verify-face", "/docs"],
    }


@app.get("/health")
def health() -> dict:
    return {"status": "ok", "model": "insightface-buffalo_sc"}


@app.post("/extract-embedding")
async def extract_embedding(image: UploadFile = File(...)) -> dict:
    data = await image.read()
    img = _decode_image(data)
    emb, det_score = _extract_single_face_embedding(img)
    return {
        "embedding": [float(x) for x in emb.tolist()],
        "detection_score": round(det_score, 4),
    }


@app.post("/verify-face")
async def verify_face(
    image: UploadFile = File(...),
    reference_embedding: str = Form(...),
    threshold: float = Form(0.45),
) -> dict:
    try:
        ref_list: List[float] = json.loads(reference_embedding)
        ref = np.array(ref_list, dtype=np.float32)
    except Exception as exc:
        raise HTTPException(status_code=400, detail="Invalid reference_embedding JSON.") from exc

    if ref.ndim != 1 or ref.size == 0:
        raise HTTPException(status_code=400, detail="Empty reference_embedding.")

    ref_norm = np.linalg.norm(ref)
    if ref_norm == 0:
        raise HTTPException(status_code=400, detail="Zero-norm reference_embedding.")
    ref = ref / ref_norm

    data = await image.read()
    img = _decode_image(data)
    live_emb, det_score = _extract_single_face_embedding(img)

    similarity = float(np.dot(live_emb, ref))
    verified = similarity >= threshold
    confidence_pct = max(0.0, min(100.0, round((similarity + 1.0) * 50.0, 1)))

    return {
        "verified": verified,
        "similarity": round(similarity, 4),
        "confidence_percent": confidence_pct,
        "threshold": threshold,
        "detection_score": round(det_score, 4),
        "message": (
            "Face verified successfully."
            if verified
            else "Face does not match the registered delivery partner."
        ),
    }


@app.post("/compare-faces")
async def compare_faces(
    reference_image: UploadFile = File(...),
    live_image: UploadFile = File(...),
    threshold: float = Form(0.45),
) -> dict:
    ref_img = _decode_image(await reference_image.read())
    live_img = _decode_image(await live_image.read())
    ref_emb, ref_det = _extract_single_face_embedding(ref_img)
    live_emb, live_det = _extract_single_face_embedding(live_img)

    similarity = float(np.dot(live_emb, ref_emb))
    verified = similarity >= threshold
    confidence_pct = max(0.0, min(100.0, round((similarity + 1.0) * 50.0, 1)))
    return {
        "verified": verified,
        "similarity": round(similarity, 4),
        "confidence_percent": confidence_pct,
        "threshold": threshold,
        "reference_detection_score": round(ref_det, 4),
        "live_detection_score": round(live_det, 4),
        "message": (
            "Faces match!"
            if verified
            else "Faces do not match."
        ),
    }
