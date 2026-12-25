"""Asks a mailbox for its unread mails, with IMAP.

    python3 -I mail.py look <secret.sh> <server[:port]> <user>             prints { unread, mails, problem }
    python3 -I mail.py read <secret.sh> <server[:port]> <user> <number>    marks one as read, "all" for all

The password comes from the keyring. "look" opens the mailbox so that nothing in it can change."""
import datetime
import email
import email.policy
import email.utils
import imaplib
import json
import re
import ssl
import subprocess
import sys

MOST = 25


def connect(server, user, password):
    host, _, port = server.partition(":")
    port = int(port or 993)
    secure = ssl.create_default_context()
    if host in ("127.0.0.1", "localhost"):          # Proton Mail Bridge and the like, with a certificate of their own
        secure.check_hostname = False
        secure.verify_mode = ssl.CERT_NONE
    if port in (143, 1143):
        box = imaplib.IMAP4(host, port, timeout=20)
        box.starttls(secure)
    else:
        box = imaplib.IMAP4_SSL(host, port, ssl_context=secure, timeout=20)
    if password.isascii():
        box.login(user, password)
    else:
        box.authenticate("PLAIN", lambda _: f"\0{user}\0{password}".encode())
    return box


def when(text):
    try:
        time = email.utils.parsedate_to_datetime(text)
        return int((time if time.tzinfo else time.replace(tzinfo=datetime.timezone.utc)).timestamp() * 1000)
    except (ValueError, TypeError, IndexError, OverflowError):
        return 0


def plain(text, longest):
    return re.sub(r"\s+", " ", str(text or "")).strip()[:longest]


def look(box):
    box.select("INBOX", readonly=True)
    age = (box.response("UIDVALIDITY")[1] or [b""])[0] or b""
    numbers = (box.uid("SEARCH", None, "UNSEEN")[1][0] or b"").split()
    mails = []
    if numbers:
        parts = box.uid("FETCH", b",".join(numbers[-MOST:]).decode(), "(BODY.PEEK[HEADER.FIELDS (FROM SUBJECT DATE)])")[1]
        for part in parts:
            if not isinstance(part, tuple):
                continue
            number = re.search(rb"UID (\d+)", part[0])
            head = email.message_from_bytes(part[1], policy=email.policy.default)
            try:
                people = head["from"].addresses
                sender, address = (people[0].display_name or people[0].addr_spec, people[0].addr_spec) if people else (head["from"], "")
            except (AttributeError, IndexError, ValueError, TypeError):
                sender, address = email.utils.parseaddr(str(head.get("from", "")))
            try:
                subject = head["subject"]
            except (ValueError, IndexError):
                subject = ""
            mails.append({"number": number[1].decode() if number else "", "age": age.decode(), "from": plain(sender or address, 80), "address": plain(address, 120),
                          "subject": plain(subject, 200), "at": when(head.get("date", ""))})
    return {"unread": len(numbers), "mails": mails[::-1], "problem": ""}


def main():
    what, secret, server, user = sys.argv[1:5]
    try:
        password = subprocess.run([secret, "get", f"mail:{user}"], capture_output=True, text=True, check=False).stdout.rstrip("\n")
        if not password:
            return {"problem": "The password is missing", "wait": True}
        box = connect(server, user, password)
        try:
            if what == "read":
                box.select("INBOX")
                numbers = sys.argv[5]
                if numbers == "all":
                    numbers = b",".join((box.uid("SEARCH", None, "UNSEEN")[1][0] or b"").split()).decode()
                if numbers:
                    box.uid("STORE", numbers, "+FLAGS.SILENT", r"(\Seen)")
            return look(box)
        finally:
            try:
                box.logout()
            except (OSError, imaplib.IMAP4.error):
                pass
    except ssl.SSLCertVerificationError as e:
        return {"problem": f"The server can't prove who it is: {e.verify_message}"}
    except imaplib.IMAP4.error as e:
        said = plain(e.args[0].decode("utf-8", "replace") if e.args and isinstance(e.args[0], bytes) else e, 160)
        wrong = re.search(r"auth|login|password|credential", said, re.I)
        # Not again by itself: some services lock an account after a few wrong passwords
        return {"problem": f"The server says: {said}", "wait": bool(wrong)}
    except (OSError, ValueError) as e:
        return {"problem": "It does not answer" if isinstance(e, OSError) else plain(e, 160)}


print(json.dumps(main()))
