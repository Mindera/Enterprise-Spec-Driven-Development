#!/usr/bin/env python3
"""Draws assets/espec-jira-board.gif: the espec steps as a Jira board, one column per status.

The ticket BILL-142 moves through the statuses of
product-ai/ticket-templates/jira-feature-definition.md, one frame per status. Each column shows the
command that moves the ticket into it (the Ticket status table of template/espec/AGENTS.md) and
whose step that is. When a status, a command or who runs it changes, edit COLUMNS below and run:

    python3 scripts/assets/jira-board-gif.py

Needs Pillow and numpy, and the macOS system fonts Avenir Next, Avenir and Menlo, so that the look
matches assets/espec-workflow.gif. It is not part of CI.
"""
import os
import sys
from functools import lru_cache
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "espec-jira-board.gif"

COLUMNS = [
    dict(name="Draft", who="Product", chip="flag: new",
         cmd=["/espec:feature-", "definition"],
         desc="Interview: what and why. Feature flag, prototype",
         head="DRAFT · PRODUCT WRITES THE DEFINITION",
         line="/espec:feature-definition: what and why, never how. Feature flag asked. No designs? A prototype to validate."),
    dict(name="Waiting for analytics", who="Product", note="optional", chip="waits: ANA-45",
         cmd=["analytics.", "follow_up"],
         desc="The Analytics team says what to measure",
         head="WAITING FOR ANALYTICS · ONLY WHEN THE FOLLOW-UP IS ON",
         line="analytics.follow_up: enabled · ANA-45 asks the Analytics team what to measure. BILL-142 waits for the answer."),
    dict(name="Ready for tech proposal", who="Product", chip="readiness ✓",
         cmd=["/espec:inspect-", "feature-", "definition"],
         desc="Readiness check passed",
         head="READY FOR TECH PROPOSAL · THE HAND-OFF TO ENGINEERING",
         line="/espec:inspect-feature-definition: every line ✓ · feature flag answered, prototype validated, analytics complete."),
    dict(name="In technical assessment", who="Engineering", chip="assessing",
         cmd=["/espec:assess"],
         desc="The ticket read against the code",
         head="IN TECHNICAL ASSESSMENT · THE TICKET AGAINST THE CODE",
         line="/espec:assess: what exists today, whether the feature flag holds, 4 dependencies to confirm, 1 spike."),
    dict(name="Further discovery required", who="Engineering", note="if needed", chip="1 blocking",
         cmd=["/espec:assess"],
         desc="Product decides, owners confirm, spikes run",
         head="FURTHER DISCOVERY REQUIRED · ONLY WHEN SOMETHING BLOCKS",
         line="/espec:assess ends here: FT-1 cannot meet the 10-second outcome. Product decides, the owners confirm."),
    dict(name="Assessed, ready for tech proposal", who="Engineering", chip="0 blocking",
         cmd=["/espec:assess"],
         desc="Nothing blocks. Scope agreed",
         head="ASSESSED, READY FOR TECH PROPOSAL",
         line="/espec:assess again: FT-1 decided, dependencies confirmed, spike passed. The description is the agreed scope."),
    dict(name="Tech proposal in review", who="Engineering", chip="proposal PR",
         cmd=["/espec:tech-", "proposal"],
         desc="Specs and tasks. QA inspects it",
         head="TECH PROPOSAL IN REVIEW",
         line="/espec:tech-proposal, then /espec:inspect-tech-proposal: 6 requirements, 11 scenarios, 14 tasks. Approve."),
    dict(name="In progress", who="Engineering", chip="9/14 tasks",
         cmd=["/espec:", "implementation", "/espec:review"],
         desc="Task by task, then the code review",
         head="IN PROGRESS",
         line="/espec:implementation: task by task, tests, pull-request.md. Then /espec:review walks the diff."),
    dict(name="Ready for acceptance", who="Engineering", chip="QA verified",
         cmd=["/espec:", "implementation"],
         desc="Every task checked. It can be tried",
         head="READY FOR ACCEPTANCE · BUILT AND VERIFIED BY QA",
         line="Every task checked: the acceptance request says where to try it and, per criterion, what product should see."),
    dict(name="Accepted / Ready for release", who="Product", note="by hand", chip="accepted",
         cmd=[],
         desc="Product has seen it work",
         head="ACCEPTED / READY FOR RELEASE · THE ONE MOVE A PERSON MAKES",
         line='The product owner tries it and replies "Accepted" on BILL-142, or says which criterion is not as defined.'),
    dict(name="Done / Released", who="Engineering", chip="archived",
         cmd=["/espec:archive"],
         desc="Specs updated, release note, flag removal ticket",
         head="DONE / RELEASED · ARCHIVED",
         line="/espec:archive: main specs updated, release note on the ticket, a new ticket to remove the feature flag."),
]
LAST = dict(head="THE COMMANDS MOVE THE TICKET · YOUR BOARD, YOUR COLUMN NAMES",
            line="tickets.move: enabled · each command moves BILL-142 itself. tickets.columns holds your board's own names.")
TITLE_LINE = "ESPEC ON A JIRA BOARD · EACH COMMAND MOVES BILL-142 TO ITS COLUMN"
CARD_KEY, CARD_TITLE = "BILL-142", "Export invoices as CSV"
DURATION, LAST_DURATION = 3000, 5000

# ---- look: the palette and lettering of assets/espec-workflow.gif
W, H = 1600, 720
PAGE, DARK, GREEN, MINT = (244, 244, 240), (25, 25, 22), (31, 122, 71), (95, 211, 141)
AVENIR, AVNEXT, MENLO = ("/System/Library/Fonts/Avenir.ttc", "/System/Library/Fonts/Avenir Next.ttc",
                         "/System/Library/Fonts/Menlo.ttc")
SS = 8  # text is drawn this many times larger and averaged down, which gives fractional positions


def style(path, index, size, gamma=0.7, tracking=0.0, stroke=0):
    return (path, index, size, gamma, tracking, stroke)


HEADER = style(AVNEXT, 2, 16.5)            # Demi Bold
TAG = style(AVNEXT, 5, 13.0)               # Medium
NOTE = style(AVENIR, 1, 13.0)              # Book Oblique
BODY = style(AVENIR, 0, 13.5)              # Book
CMD = style(MENLO, 1, 12.0, 0.8)           # Bold
KEY = style(MENLO, 1, 12.5, 0.8)
CARD = style(AVNEXT, 2, 14.5)
CHIP = style(AVENIR, 0, 12.5)
CAPS = style(AVNEXT, 0, 19.0, 0.85, 3.0)   # Bold, letter-spaced
MONO = style(MENLO, 0, 19.0, 0.6, 0.0, 1)

# column states: fill, border, border width, heading, text, command
LOOK = {
    "dim":    dict(fill=(247, 247, 245), border=(241, 241, 236), bw=2, head=(186, 186, 181), text=(196, 199, 194), cmd=(165, 205, 182)),
    "normal": dict(fill=(255, 255, 255), border=(236, 236, 230), bw=2, head=DARK, text=(98, 108, 96), cmd=GREEN),
    "hi":     dict(fill=(212, 235, 217), border=GREEN, bw=3, head=DARK, text=(62, 76, 64), cmd=GREEN),
}
TAG_LOOK = {  # who moves the ticket: pill fill and text, per column state
    "Product":     dict(normal=((212, 235, 217), GREEN), hi=((255, 255, 255), GREEN), dim=((235, 242, 236), (165, 205, 182))),
    "Engineering": dict(normal=((232, 232, 226), (88, 88, 82)), hi=((255, 255, 255), (88, 88, 82)), dim=((240, 240, 236), (190, 190, 185))),
}


@lru_cache(maxsize=None)
def face(path, index, px):
    return ImageFont.truetype(path, px, index=index)


def text_width(text, st):
    path, index, size, _, tracking, _ = st
    return face(path, index, int(size * 64)).getlength(text) / 64 + tracking * len(text)


@lru_cache(maxsize=None)
def big_mask(text, st):
    path, index, size, _, tracking, stroke = st
    f = face(path, index, int(round(size * SS)))
    asc, desc = f.getmetrics()
    pad = 4 * SS
    xs, w = [], 0.0
    for ch in text:
        xs.append(w)
        w += f.getlength(ch) + tracking * SS
    width = int(max(w, f.getlength(text))) + 2 * pad + int(size * SS)
    img = Image.new("L", (width, asc + desc + 2 * pad), 0)
    d = ImageDraw.Draw(img)
    if tracking:
        for ch, x in zip(text, xs):
            d.text((pad + x, pad), ch, font=f, fill=255, stroke_width=stroke, stroke_fill=255)
    else:
        d.text((pad, pad), text, font=f, fill=255, stroke_width=stroke, stroke_fill=255)
    return np.asarray(img, dtype=np.float32) / 255.0, pad, pad + asc


def box_down(big, ox, oy, s=SS):
    b = np.pad(big, ((oy, s), (ox, s)))
    h, w = (b.shape[0] // s) * s, (b.shape[1] // s) * s
    return b[:h, :w].reshape(h // s, s, w // s, s).mean(axis=(1, 3))


def blend(arr, x0, y0, cov, colour, levels):
    """Lay a coverage map (0 to 1) of one colour over the picture, in a few steps to keep the palette small."""
    cov = np.round(np.clip(cov, 0, 1) * levels) / levels
    h, w = cov.shape
    ya, xa = max(0, y0), max(0, x0)
    yb, xb = min(arr.shape[0], y0 + h), min(arr.shape[1], x0 + w)
    if yb <= ya or xb <= xa:
        return
    c = cov[ya - y0:yb - y0, xa - x0:xb - x0][..., None]
    reg = arr[ya:yb, xa:xb].astype(np.float32)
    arr[ya:yb, xa:xb] = np.round(reg * (1 - c) + np.array(colour, dtype=np.float32) * c).astype(np.uint8)


def draw_text(arr, text, st, x, y, colour, align="left"):
    """Text with its origin at x and its baseline at y, both fractional."""
    if align == "center":
        x -= text_width(text, st) / 2
    big, pad, base = big_mask(text, st)
    tx, ty = int(round(x * SS)) - pad, int(round(y * SS)) - base
    left, top = tx // SS, ty // SS
    blend(arr, left, top, box_down(big, tx - left * SS, ty - top * SS) ** st[3], colour, 8)


def wrap(text, st, width):
    lines, cur = [], ""
    for word in text.split():
        trial = (cur + " " + word).strip()
        if cur and text_width(trial, st) > width:
            lines.append(cur)
            cur = word
        else:
            cur = trial
    return lines + [cur] if cur else lines


def shape(draw_fn, x0, y0, x1, y1, s=4):
    """Coverage of a shape drawn by draw_fn on a canvas s times larger, for the box x0..x1, y0..y1."""
    w, h = int(x1 - x0), int(y1 - y0)
    img = Image.new("L", (w * s, h * s), 0)
    draw_fn(ImageDraw.Draw(img), s)
    return np.asarray(img, dtype=np.float32).reshape(h, s, w, s).mean(axis=(1, 3)) / 255.0


def rrect(arr, x0, y0, x1, y1, r, fill, border=None, bw=0):
    def outer(d, s):
        d.rounded_rectangle([0, 0, (x1 - x0) * s - 1, (y1 - y0) * s - 1], radius=r * s, fill=255)

    def inner(d, s):
        d.rounded_rectangle([bw * s, bw * s, (x1 - x0 - bw) * s - 1, (y1 - y0 - bw) * s - 1], radius=max(0, r - bw) * s, fill=255)

    if border is not None and bw:
        blend(arr, x0, y0, shape(outer, x0, y0, x1, y1), border, 4)
        blend(arr, x0, y0, shape(inner, x0, y0, x1, y1), fill, 4)
    else:
        blend(arr, x0, y0, shape(outer, x0, y0, x1, y1), fill, 4)


def shadow(arr, x0, y0, x1, y1, r, colour, strength, blur, dy):
    m = blur * 3
    img = Image.new("L", (x1 - x0 + 2 * m, y1 - y0 + 2 * m), 0)
    ImageDraw.Draw(img).rounded_rectangle([m, m + dy, m + x1 - x0 - 1, m + dy + y1 - y0 - 1], radius=r, fill=255)
    cov = np.asarray(img.filter(ImageFilter.GaussianBlur(blur)), dtype=np.float32) / 255.0 * strength
    blend(arr, x0 - m, y0 - m, cov, colour, 50)   # steps of 2 percent


def tick(arr, cx, cy, colour):
    def fn(d, s):
        d.line([(6 * s, 16 * s), (13 * s, 23 * s), (26 * s, 8 * s)], fill=255, width=int(3.5 * s), joint="curve")
    blend(arr, cx - 16, cy - 16, shape(fn, 0, 0, 32, 32), colour, 4)


# ---- layout
N = len(COLUMNS)
COL_W, COL_Y0, COL_Y1 = 131, 88, 540
PAD = 9
INNER = COL_W - 2 * PAD
CARD_Y, CARD_H = COL_Y0 + 150, 126
BAR = (40, 564, 1560, 682)


def col_x(i):
    return int(round(40 + i * (1520 - COL_W) / (N - 1)))


def draw_column(arr, i, state):
    c, look = COLUMNS[i], LOOK[state]
    x = col_x(i)
    if state == "hi":
        shadow(arr, x, COL_Y0, x + COL_W, COL_Y1, 12, GREEN, 0.20, 9, 5)
    rrect(arr, x, COL_Y0, x + COL_W, COL_Y1, 12, look["fill"], look["border"], look["bw"])
    y = COL_Y0 + 31
    for ln in wrap(c["name"], HEADER, INNER):
        draw_text(arr, ln, HEADER, x + PAD, y, look["head"])
        y += 20
    fill, ink = TAG_LOOK[c["who"]][state]
    tw = int(round(text_width(c["who"], TAG))) + 18
    ty = COL_Y0 + 100
    rrect(arr, x + PAD - 1, ty, x + PAD - 1 + tw, ty + 24, 12, fill)
    draw_text(arr, c["who"], TAG, x + PAD + 8, ty + 16.5, ink)
    if c.get("note"):
        draw_text(arr, c["note"], NOTE, x + PAD, ty + 43, look["text"])
    # what espec does in this status
    rrect(arr, x + PAD, COL_Y0 + 296, x + COL_W - PAD, COL_Y0 + 298, 0, look["border"] if state != "hi" else (176, 214, 188))
    y = COL_Y0 + 322
    for ln in c["cmd"]:
        draw_text(arr, ln, CMD, x + PAD, y, look["cmd"])
        y += 16
    y += 6 if c["cmd"] else 0
    for ln in wrap(c["desc"], BODY, INNER):
        draw_text(arr, ln, BODY, x + PAD, y, look["text"])
        y += 18
    assert y - 18 < COL_Y1 - 10, (c["name"], y)


def draw_card(arr, i, lifted):
    c = COLUMNS[i]
    x0, x1, y0, y1 = col_x(i) + PAD - 1, col_x(i) + COL_W - PAD + 1, CARD_Y, CARD_Y + CARD_H
    shadow(arr, x0, y0, x1, y1, 9, DARK, 0.22 if lifted else 0.12, 6 if lifted else 4, 4 if lifted else 2)
    rrect(arr, x0, y0, x1, y1, 9, (255, 255, 255), (214, 222, 214) if lifted else (228, 228, 222), 2)
    rrect(arr, x0 + 10, y0 + 12, x0 + 21, y0 + 23, 3, GREEN)
    draw_text(arr, CARD_KEY, KEY, x0 + 27, y0 + 22, GREEN)
    who = GREEN if c["who"] == "Product" else (88, 88, 82)
    rrect(arr, x1 - 24, y0 + 10, x1 - 9, y0 + 25, 7.5, who)
    y = y0 + 47
    for ln in wrap(CARD_TITLE, CARD, x1 - x0 - 20):
        draw_text(arr, ln, CARD, x0 + 10, y, DARK)
        y += 18
    cw = int(round(text_width(c["chip"], CHIP))) + 14
    rrect(arr, x0 + 9, y1 - 32, x0 + 9 + cw, y1 - 10, 6, PAGE)
    draw_text(arr, c["chip"], CHIP, x0 + 16, y1 - 16.5, (98, 108, 96))


def frame(current, final=False):
    arr = np.empty((H, W, 3), np.uint8)
    arr[:] = PAGE
    draw_text(arr, TITLE_LINE, CAPS, 44, 60, (92, 92, 86))
    # legend, right-aligned: who runs the step that moves the ticket into a column
    x = 1560
    for who in ("Engineering", "Product"):
        fill, ink = TAG_LOOK[who]["normal"]
        tw = int(round(text_width(who, TAG))) + 18
        x -= tw
        rrect(arr, x, 40, x + tw, 64, 12, fill)
        draw_text(arr, who, TAG, x + 9, 56.5, ink)
        x -= 10
    draw_text(arr, "whose step:", NOTE, x - text_width("whose step:", NOTE), 56.5, (120, 124, 116))
    for i in range(N):
        state = "normal" if final or i < current else ("hi" if i == current else "dim")
        draw_column(arr, i, state)
        if i == current:
            draw_card(arr, i, lifted=not final)
        elif i < current:
            tick(arr, col_x(i) + COL_W // 2, CARD_Y + CARD_H // 2, (164, 205, 180))
    rrect(arr, BAR[0], BAR[1], BAR[2], BAR[3], 22, DARK)
    cap = LAST if final else COLUMNS[current]
    for kind, text, st in (("head", cap["head"], CAPS), ("line", cap["line"], MONO)):
        assert text_width(text, st) < BAR[2] - BAR[0] - 64, (kind, text, text_width(text, st))
    number = "" if final else "%d · " % (current + 1)
    draw_text(arr, number + cap["head"], CAPS, 71.875, BAR[1] + 44.875, MINT)
    draw_text(arr, cap["line"], MONO, 71.25, BAR[1] + 79.875, (244, 244, 240))
    return arr


def encode(frames, durations, path):
    """A full first frame, then only the pixels that change. Checks what a reader decodes."""
    images, prev = [], None
    for arr in frames:
        colours, inverse = np.unique(arr.reshape(-1, 3), axis=0, return_inverse=True)
        assert len(colours) <= 255, "%d colours in one frame: lower the blend levels" % len(colours)
        index = inverse.reshape(arr.shape[:2]).astype(np.uint8)
        palette = np.zeros((256, 3), np.uint8)
        palette[:len(colours)] = colours
        spare = None
        if prev is not None:
            spare = len(colours)
            index[(arr == prev).all(axis=2)] = spare
        im = Image.fromarray(index)
        im.putpalette(palette.flatten().tolist())
        if spare is not None:
            im.info["transparency"] = spare
        images.append(im)
        prev = arr
    images[0].save(path, save_all=True, append_images=images[1:], duration=durations, loop=0, disposal=1, optimize=False)
    back = Image.open(path)
    assert back.n_frames == len(frames), (back.n_frames, len(frames))
    for i in range(back.n_frames):
        back.seek(i)
        assert (np.array(back.convert("RGB")) == frames[i]).all(), "frame %d differs after encoding" % i
        assert back.info.get("duration") == durations[i], (i, back.info.get("duration"))
    return os.path.getsize(path)


def main():
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else OUT
    frames = [frame(i) for i in range(N)] + [frame(N - 1, final=True)]
    size = encode(frames, [DURATION] * N + [LAST_DURATION], out)
    print("%s: %d frames, %dx%d, %d bytes" % (out, len(frames), W, H, size))


if __name__ == "__main__":
    main()
