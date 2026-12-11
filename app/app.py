from flask import Flask, jsonify, abort
import socket

app = Flask(__name__)

NOTICES = [
    {
        "id": 1,
        "title": "폭설로 인한 수업 운영 안내",
        "category": "긴급",
        "content": "폭설 발생 시 수업 운영 변경 사항을 학교 공지를 통해 확인해 주세요."
    },
    {
        "id": 2,
        "title": "교내 정전 점검 안내",
        "category": "시설",
        "content": "일부 건물의 전기 설비 점검이 예정되어 있습니다."
    },
    {
        "id": 3,
        "title": "캠퍼스 안전 수칙 안내",
        "category": "안전",
        "content": "긴급 상황 발생 시 안내 방송과 학교의 공식 지침을 따라 주세요."
    }
]


@app.get("/health")
def health():
    return jsonify(status="ok", server=socket.gethostname())


@app.get("/api/notices")
def get_notices():
    return jsonify(NOTICES)


@app.get("/api/notices/<int:notice_id>")
def get_notice(notice_id):
    notice = next((n for n in NOTICES if n["id"] == notice_id), None)

    if notice is None:
        abort(404)

    return jsonify(notice)


@app.get("/api/server")
def get_server():
    return jsonify(server=socket.gethostname())


if __name__ == "__main__":
    app.run(host="127.0.0.1", port=8000)

