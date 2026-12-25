#!/usr/bin/env python3
"""
qris_dynamic.py — generate QRIS dinamis dari QRIS statis merchant.
"""
import sys
import crcmod
import qrcode

CRC = crcmod.mkCrcFun(0x11021, initCrc=0xFFFF, xorOut=0x0000, rev=False)


def tlv(tag: str, value: str) -> str:
    return f"{tag}{len(value):02d}{value}"


def parse(qris: str) -> dict:
    fields = {}
    i = 0
    while i + 4 <= len(qris):
        tag = qris[i:i + 2]
        try:
            ln = int(qris[i + 2:i + 4])
        except ValueError:
            break
        val = qris[i + 4:i + 4 + ln]
        fields[tag] = val
        i += 4 + ln
    return fields


def make_dynamic(static_qris: str, amount: int, ref: str) -> str:
    fields = parse(static_qris)
    fields["01"] = "12"
    fields["54"] = str(amount)
    fields["62"] = tlv("05", ref)
    fields.pop("63", None)
    payload = "".join(tlv(t, fields[t]) for t in sorted(fields))
    payload += "6304"
    crc = CRC(payload.encode("ascii")) & 0xFFFF
    payload += f"{crc:04X}"
    return payload


def render(payload: str, out: str) -> None:
    qr = qrcode.QRCode(
        version=None,
        error_correction=qrcode.constants.ERROR_CORRECT_M,
        box_size=10,
        border=4,
    )
    qr.add_data(payload)
    qr.make(fit=True)
    img = qr.make_image(fill_color="black", back_color="white")
    img.save(out)


def main():
    if len(sys.argv) < 4:
        print(
            "usage: qris_dynamic.py <static_qris> <amount> <ref> [out.png]",
            file=sys.stderr,
        )
        sys.exit(1)
    static = sys.argv[1].strip()
    amount = int(sys.argv[2])
    ref = sys.argv[3].strip()
    out = sys.argv[4] if len(sys.argv) > 4 else f"qris_{ref}.png"
    dyn = make_dynamic(static, amount, ref)
    render(dyn, out)
    print(dyn)
    print(f"[+] saved {out}", file=sys.stderr)


if __name__ == "__main__":
    main()