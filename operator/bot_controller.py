#!/usr/bin/env python3
"""
bot_controller.py — operator-side Telegram bot.
Bridge antara operator dan implant. Generate QRIS dinamis + relay.
"""
import os
import sys
import time
import requests

TOKEN = os.environ.get("ARCH_BOT_TOKEN", "PASTE_BOT_TOKEN_HERE")
OPERATOR_CHAT_ID = os.environ.get("ARCH_CHAT_ID", "PASTE_CHAT_ID_HERE")
STATIC_QRIS = os.environ.get("ARCH_STATIC_QRIS", "")

API = f"https://api.telegram.org/bot{TOKEN}"


def send_message(text: str) -> None:
    requests.post(
        f"{API}/sendMessage",
        data={"chat_id": OPERATOR_CHAT_ID, "text": text},
        timeout=10,
    )


def send_photo(path: str, caption: str = "") -> None:
    with open(path, "rb") as f:
        requests.post(
            f"{API}/sendPhoto",
            data={"chat_id": OPERATOR_CHAT_ID, "caption": caption},
            files={"photo": f},
            timeout=30,
        )


def qris_dynamic(amount: int, ref: str):
    import crcmod
    import qrcode

    crc = crcmod.mkCrcFun(0x11021, initCrc=0xFFFF, xorOut=0x0000, rev=False)

    def tlv(t, v):
        return f"{t}{len(v):02d}{v}"

    fields = {}
    i = 0
    s = STATIC_QRIS
    while i + 4 <= len(s):
        tag = s[i:i + 2]
        try:
            ln = int(s[i + 2:i + 4])
        except ValueError:
            break
        fields[tag] = s[i + 4:i + 4 + ln]
        i += 4 + ln

    fields["01"] = "12"
    fields["54"] = str(amount)
    fields["62"] = tlv("05", ref)
    fields.pop("63", None)
    payload = "".join(tlv(t, fields[t]) for t in sorted(fields))
    payload += "6304"
    payload += f"{crc(payload.encode('ascii')) & 0xFFFF:04X}"

    out = f"qris_{ref}.png"
    qr = qrcode.QRCode(
        version=None,
        error_correction=qrcode.constants.ERROR_CORRECT_M,
        box_size=10,
        border=4,
    )
    qr.add_data(payload)
    qr.make(fit=True)
    qr.make_image(fill_color="black", back_color="white").save(out)
    return payload, out


def handle(text: str) -> None:
    global STATIC_QRIS

    if text.startswith("/qris "):
        parts = text.split()
        if len(parts) < 3:
            send_message("usage: /qris <amount> <ref>")
            return
        try:
            amount = int(parts[1])
        except ValueError:
            send_message("amount invalid")
            return
        ref = parts[2]
        try:
            payload, path = qris_dynamic(amount, ref)
        except Exception as e:
            send_message(f"err: {e}")
            return
        send_photo(path, caption=f"nominal={amount} ref={ref}")
        send_message(f"payload:\n{payload}")
        return

    if text.startswith("/qris_set "):
        STATIC_QRIS = text[len("/qris_set "):].strip()
        send_message(f"static qris set, len={len(STATIC_QRIS)}")
        return

    if text.startswith("/qris_show"):
        send_message(f"static qris:\n{STATIC_QRIS[:200]}")
        return

    send_message(
        "cmds: /qris <amount> <ref> | /qris_set <static_qris> | /qris_show"
    )


def poll_loop() -> None:
    offset = 0
    while True:
        try:
            r = requests.get(
                f"{API}/getUpdates",
                params={"timeout": 20, "offset": offset},
                timeout=30,
            )
            data = r.json()
            for u in data.get("result", []):
                offset = u["update_id"] + 1
                msg = u.get("message") or {}
                chat = msg.get("chat") or {}
                if str(chat.get("id")) != str(OPERATOR_CHAT_ID):
                    continue
                text = msg.get("text", "")
                if text:
                    handle(text)
        except Exception as e:
            print(f"[!] poll err: {e}", file=sys.stderr)
            time.sleep(3)


if __name__ == "__main__":
    print("[*] bot_controller online", file=sys.stderr)
    poll_loop()