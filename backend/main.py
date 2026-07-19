import io
import os
import logging
from datetime import datetime

import firebase_admin
from fastapi import FastAPI, File, Form, UploadFile, HTTPException
from firebase_admin import auth as firebase_auth, credentials, firestore, storage

from face_utils import compare_embeddings, extract_embedding

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

# ── Lazy Firebase Init ──────────────────────────────────────
db = None
bucket = None


def ensure_firebase():
    global db, bucket
    if db is not None:
        return
    import json
    firebase_creds_json = os.environ.get("FIREBASE_SERVICE_ACCOUNT_JSON")
    if not firebase_creds_json:
        try:
            with open("service_account.json") as f:
                firebase_creds_json = f.read()
        except FileNotFoundError:
            logger.warning("service_account.json not found — Firebase unavailable")
            return
    try:
        cred = credentials.Certificate(json.loads(firebase_creds_json))
        if not firebase_admin._apps:
            firebase_admin.initialize_app(cred, {
                "storageBucket": "attendai-955da.firebasestorage.app",
            })
        db = firestore.client()
        bucket = storage.bucket()
        logger.info("Firebase initialized successfully")
    except Exception as e:
        logger.error("Firebase init failed: %s", e)


app = FastAPI(title="Attendance AI - Face Recognition API")


@app.get("/health")
async def health():
    return {"status": "ok"}


# ── POST /register-face ──────────────────────────────────────
@app.post("/register-face")
async def register_face(
    studentUid: str = Form(...),
    file: UploadFile = File(...),
):
    ensure_firebase()
    if db is None or bucket is None:
        raise HTTPException(503, "Firebase not configured")

    image_bytes = await file.read()

    embedding = extract_embedding(image_bytes)
    if embedding is None:
        raise HTTPException(400, "No face detected in the image")

    # Upload image to Firebase Storage
    blob = bucket.blob(f"faces/{studentUid}/face.jpg")
    blob.upload_from_file(io.BytesIO(image_bytes), content_type="image/jpeg")
    blob.make_public()
    image_url = blob.public_url

    # Save embedding + url to Firestore
    doc_ref = db.collection("students").document(studentUid)
    doc_ref.set({
        "faceEmbedding": embedding,
        "faceImageUrl": image_url,
        "updatedAt": datetime.utcnow().isoformat(),
    }, merge=True)

    return {"success": True, "imageUrl": image_url}


# ── POST /recognize-face ─────────────────────────────────────
@app.post("/recognize-face")
async def recognize_face(file: UploadFile = File(...)):
    ensure_firebase()
    if db is None:
        raise HTTPException(503, "Firebase not configured")

    image_bytes = await file.read()

    query_emb = extract_embedding(image_bytes)
    if query_emb is None:
        raise HTTPException(400, "No face detected in the image")

    THRESHOLD = 0.35
    best_match = None
    best_score = 0.0

    students = db.collection("students").stream()
    for doc in students:
        data = doc.to_dict()
        stored_emb = data.get("faceEmbedding")
        if not stored_emb:
            continue

        score = compare_embeddings(query_emb, stored_emb)
        if score > best_score and score >= THRESHOLD:
            best_score = score
            best_match = {
                "uid": doc.id,
                "name": f"{data.get('firstName', '')} {data.get('lastName', '')}",
                "rollNo": data.get("rollNo", ""),
                "confidence": round(score, 4),
            }

    token = None
    if best_match:
        token = firebase_auth.create_custom_token(best_match["uid"]).decode()

    return {"match": best_match, "token": token}


# ── Run ───────────────────────────────────────────────────────
if __name__ == "__main__":
    import uvicorn
    port = int(os.environ.get("PORT", 8080))
    uvicorn.run("main:app", host="0.0.0.0", port=port)
