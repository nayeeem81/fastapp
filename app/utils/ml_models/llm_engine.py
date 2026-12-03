from google import genai
from app.core.config import settings

def get_gemini_client():
    if not settings.GEMINI_API_KEY:
        raise ValueError("GEMINI_API_KEY is missing in .env")
    return genai.Client(api_key=settings.GEMINI_API_KEY)

async def stream_gemini_response(prompt: str):
    client = get_gemini_client()
    response = client.models.generate_content_stream(
        model="gemini-2.5-flash",
        contents=prompt,
    )
    for chunk in response:
        if chunk.text:
            yield chunk.text