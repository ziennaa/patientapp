import os
from pathlib import Path
from uuid import uuid4

from fastapi import FastAPI, File, Form, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
from faster_whisper import WhisperModel


app = FastAPI()


# Allow our local React dashboard to access the backend.
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


# Folder where patient recordings will be kept.
BASE_DIR = Path(__file__).resolve().parent
RECORDINGS_DIR = BASE_DIR / "recordings"

# Create backend/recordings if it does not already exist.
RECORDINGS_DIR.mkdir(exist_ok=True)
PUBLIC_BASE_URL = os.getenv(
    "PUBLIC_BASE_URL",
    "http://127.0.0.1:8000"
).rstrip("/")

# Make recordings accessible through:
# http://127.0.0.1:8000/recordings/<filename>
app.mount(
    "/recordings",
    StaticFiles(directory=str(RECORDINGS_DIR)),
    name="recordings",
)


# Keep using the model that is already working.
model = WhisperModel(
    "small",
    device="cpu",
    compute_type="int8",
)


@app.get("/")
def root():
    return {
        "status": "ok",
        "message": "Patient speech backend is running",
    }


@app.post("/transcribe")
async def transcribe(
    file: UploadFile = File(...),
    language: str = Form(...),
):
    saved_path = None

    try:
        # Determine audio extension.
        original_name = file.filename or "recording.m4a"
        extension = Path(original_name).suffix

        if not extension:
            extension = ".m4a"

        # Generate a unique filename.
        recording_id = f"{uuid4()}{extension}"

        saved_path = RECORDINGS_DIR / recording_id

        # Read uploaded audio.
        audio_bytes = await file.read()

        # Save original recording permanently.
        saved_path.write_bytes(audio_bytes)

        # Convert app language to Whisper language code.
        language_code = "hi" if language.lower() == "hindi" else "en"

        # Transcribe the saved recording.
        segments, info = model.transcribe(
            str(saved_path),
            language=language_code,
            task="transcribe",
            beam_size=5,
            vad_filter=False,
            condition_on_previous_text=False,
        )

        transcript = " ".join(
            segment.text.strip()
            for segment in segments
        ).strip()

        if not transcript:
            raise HTTPException(
                status_code=500,
                detail="Empty transcription",
            )

        # URL used by researcher dashboard.
        audio_url = f"{PUBLIC_BASE_URL}/recordings/{recording_id}"

        return {
            "transcript": transcript,
            "recordingId": recording_id,
            "audioUrl": audio_url,
        }

    except HTTPException:
        # Delete failed recording.
        if saved_path and saved_path.exists():
            saved_path.unlink()

        raise

    except Exception as error:
        # Delete failed recording.
        if saved_path and saved_path.exists():
            saved_path.unlink()

        raise HTTPException(
            status_code=500,
            detail=str(error),
        )