import numpy as np
import face_recognition


def extract_embedding(image_bytes: bytes) -> list[float] | None:
    """Extract 128-d face embedding from raw image bytes."""
    import cv2

    nparr = np.frombuffer(image_bytes, np.uint8)
    img = cv2.imdecode(nparr, cv2.IMREAD_COLOR)
    if img is None:
        return None

    rgb = cv2.cvtColor(img, cv2.COLOR_BGR2RGB)
    encodings = face_recognition.face_encodings(rgb)
    if not encodings:
        return None
    return encodings[0].tolist()


def compare_embeddings(emb1: list[float], emb2: list[float]) -> float:
    """Return cosine similarity between two 128-d embeddings (0 to 1)."""
    a = np.array(emb1)
    b = np.array(emb2)
    norm = np.linalg.norm(a) * np.linalg.norm(b)
    if norm == 0:
        return 0.0
    return float(np.dot(a, b) / norm)
