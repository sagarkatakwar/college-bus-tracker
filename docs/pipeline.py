"""Draws docs/pipeline.svg.

Run from the repo root:  python docs/pipeline.py
Colours mean the same in all my repos: blue is input, grey is processing,
orange is the model or decision rule, green is output.
"""
import json
from html import escape
from pathlib import Path

DOCS = Path(__file__).resolve().parent
FONT = "Helvetica, Arial, sans-serif"
INK, QUIET, LINE = "#1f2328", "#57606a", "#6e7781"
FILL = {"input": "#dce9f9", "process": "#eceef1", "model": "#fde4cd", "output": "#d8efdd", "plain": "#ffffff"}
EDGE = {"input": "#2f6fbf", "process": "#6e7781", "model": "#c9621a", "output": "#2b8a4b", "plain": "#afb8c1"}


class Figure:
    def __init__(self, width, height):
        self.width, self.height, self.parts = width, height, []

    def box(self, x, y, w, h, kind, title=None, lines=(), dashed=False, top=None, sheets=0):
        """A block. Text is centred unless [top] gives the first baseline."""
        dash = ' stroke-dasharray="6 4"' if dashed else ""
        for i in range(sheets, -1, -1):
            self.parts.append(f'<rect class="box" x="{x + 5 * i}" y="{y - 5 * i}" width="{w}" height="{h}" rx="6" '
                              f'fill="{FILL[kind]}" stroke="{EDGE[kind]}" stroke-width="1.4"{dash}/>')
        rows = ([(title, 15.5, 700, INK)] if title else []) + [(s, 14, 400, INK) for s in lines]
        baseline = top if top is not None else y + h / 2 - (len(rows) - 1) * 9.5 + 5
        for text, size, weight, colour in rows:
            self.text(text, x + w / 2, baseline, size, weight, colour)
            baseline += 19

    def text(self, s, x, y, size=14, weight=400, colour=INK, anchor="middle"):
        self.parts.append(f'<text x="{x:.1f}" y="{y:.1f}" font-size="{size}" font-weight="{weight}" '
                          f'fill="{colour}" text-anchor="{anchor}">{escape(s)}</text>')

    def arrow(self, *points, dashed=False):
        dash = ' stroke-dasharray="6 4"' if dashed else ""
        path = "L".join(f"{x:.1f} {y:.1f}" for x, y in points)
        self.parts.append(f'<path d="M{path}" fill="none" stroke="{LINE}" stroke-width="1.4"{dash} marker-end="url(#tip)"/>')

    def frame(self, x, y, w, h):
        self.parts.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="#ffffff" stroke="#d0d7de"/>')

    def curve(self, values, x, y, w, h, colour, lo=None, hi=None, width=1.6, dash=None, start=0, count=None):
        """A small line plot. None leaves a gap."""
        known = [v for v in values if v is not None]
        lo, hi = min(known) if lo is None else lo, max(known) if hi is None else hi
        last = (count or len(values)) - 1
        runs, run = [], []
        for i, v in enumerate(values):
            if v is None:
                runs.append(run)
                run = []
            else:
                run.append(f"{x + (start + i) / last * w:.1f} {y + h - (v - lo) / (hi - lo) * h:.1f}")
        style = f' stroke-dasharray="{dash}"' if dash else ""
        for r in runs + [run]:
            if len(r) > 1:
                self.parts.append(f'<path d="M{"L".join(r)}" fill="none" stroke="{colour}" stroke-width="{width}" '
                                  f'stroke-linejoin="round"{style}/>')

    def stages(self, *names):
        for name, x in names:
            self.text(name, x, 24, 14, 700, QUIET)

    def legend(self, *names, y=None):
        y, x = y or self.height - 16, 16
        for kind, name in names:
            dash = ' stroke-dasharray="4 3"' if kind == "training" else ""
            fill, edge = (FILL["plain"], LINE) if kind == "training" else (FILL[kind], EDGE[kind])
            self.parts.append(f'<rect x="{x}" y="{y - 11}" width="20" height="13" rx="3" fill="{fill}" stroke="{edge}"{dash}/>')
            self.text(name, x + 27, y, 13.5, 400, QUIET, "start")
            x += 27 + len(name) * 7 + 26

    def save(self, title, description):
        body = "\n".join(self.parts)
        (DOCS / "pipeline.svg").write_text(
            f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {self.width} {self.height}" '
            f'width="{self.width}" height="{self.height}" role="img" font-family="{FONT}">\n'
            f"<title>{escape(title)}</title>\n<desc>{escape(description)}</desc>\n"
            '<defs><marker id="tip" viewBox="0 0 8 8" refX="7" refY="4" markerWidth="7" markerHeight="7" orient="auto">'
            f'<path d="M0 0.8L7.4 4L0 7.2z" fill="{LINE}"/></marker></defs>\n'
            f'<rect width="{self.width}" height="{self.height}" fill="#ffffff"/>\n{body}\n</svg>\n',
            encoding="utf-8", newline="\n")


def main():
    sample = json.loads((DOCS / "pipeline-sample.json").read_text(encoding="utf-8"))
    blue, green = EDGE["input"], EDGE["output"]

    f = Figure(960, 430)
    f.stages(("Input", 91), ("Preprocessing", 278), ("Fusion model", 500), ("Post-processing", 688), ("Output", 860))

    def track(points, x, y, w, h, colour, width=1.8, box=None):
        """Points in metres, drawn to fit. Returns the function that places a point."""
        xs, ys = zip(*(box or points))
        size = min(w / (max(xs) - min(xs)), h / (max(ys) - min(ys)))
        left, low = x + (w - size * (max(xs) - min(xs))) / 2, y + (h + size * (max(ys) - min(ys))) / 2
        place = lambda p: (left + (p[0] - min(xs)) * size, low - (p[1] - min(ys)) * size)  # noqa: E731
        path = "L".join("{:.1f} {:.1f}".format(*place(p)) for p in points)
        f.parts.append(f'<path d="M{path}" fill="none" stroke="{colour}" stroke-width="{width}" stroke-linejoin="round"/>')
        return place, size

    f.box(16, 40, 150, 106, "input", "GPS fix", ("position, speed", "and accuracy"), top=60)
    f.frame(26, 104, 130, 34)
    # The road runs south here, so the picture is turned to fit a wide frame.
    turned = [(-p[1], p[0]) for p in sample["gps"]]
    line = [(-p[1], p[0]) for p in sample["road"] if min(t[0] for t in turned) - 20 <= -p[1] <= max(t[0] for t in turned) + 20]
    place, _ = track(line, 34, 108, 114, 26, "#b6c2cf", 1.6, box=line + turned)
    for p in turned:
        f.parts.append('<circle cx="{:.1f}" cy="{:.1f}" r="2.2" fill="{}"/>'.format(*place(p), blue))

    f.box(16, 162, 150, 92, "input", "Bus route", ("27 km of road",), top=182)
    track(sample["route"], 30, 208, 122, 40, blue)

    f.box(16, 270, 150, 106, "input", "Phone motion", ("recorded rides only",), top=290)
    f.frame(26, 316, 130, 52)
    f.curve(sample["shaking"], 30, 320, 122, 44, blue, lo=0, width=0.8)

    f.box(196, 40, 164, 106, "process", "Match to the road", ("nearest point close to", "the last one, skipped if", "too far off, 50 m or so"))
    f.arrow((166, 93), (194, 93))
    f.box(196, 162, 164, 92, "process", "Measure the road", ("metres from the", "first stop"))
    f.arrow((166, 208), (194, 208))
    f.arrow((278, 162), (278, 148))
    f.box(196, 270, 164, 106, "process", "Shaking level", ("every 2 seconds:", "standing, moving", "or not known"))
    f.arrow((166, 323), (194, 323))

    f.box(398, 60, 204, 296, "model", "Kalman filter", ("state: metres along the", "road and speed, 2 × 1", "uncertainty, 2 × 2"), top=84)
    f.box(414, 152, 172, 84, "plain", "Predict", ("speed drifts back to", "the usual speed"))
    f.box(414, 258, 172, 84, "plain", "Correct", ("with GPS, or with zero", "speed when standing"))
    f.arrow((470, 236), (470, 256))
    f.arrow((530, 258), (530, 238))
    f.arrow((360, 93), (380, 93), (380, 286), (412, 286))
    f.text("fix", 372, 86, 13, 400, QUIET)
    f.arrow((360, 323), (412, 323))

    f.box(632, 60, 112, 118, "process", "Back to map", ("metres along", "the road to", "a position"))
    f.box(632, 238, 112, 118, "process", "Give up", ("after 5 minutes", "without GPS"))
    f.arrow((602, 119), (630, 119))
    f.arrow((688, 178), (688, 236))
    f.arrow((744, 119), (774, 119))
    f.arrow((744, 297), (774, 297))

    f.box(776, 40, 168, 208, "output", "Estimated position", ("60 s after GPS stopped",), top=60)
    f.frame(786, 90, 148, 126)
    f.parts.append('<clipPath id="map"><rect x="787" y="91" width="146" height="124"/></clipPath><g clip-path="url(#map)">')
    reach = 2 * sample["errorMetres"] + 60
    corner = [(-reach, -reach), (reach, reach)]
    place, size = track(sample["road"], 786, 90, 148, 126, "#8c959f", 2.4, box=corner)
    x, y = place((0, 0))
    f.parts.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{2 * sample["errorMetres"] * size:.1f}" fill="{green}" '
                   f'fill-opacity="0.14" stroke="{green}"/><circle cx="{x:.1f}" cy="{y:.1f}" r="5" fill="{green}"/>')
    x, y = place(sample["hidden"])
    f.parts.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="4.5" fill="#ffffff" stroke="{INK}" stroke-width="1.8"/></g>')
    f.parts.append(f'<circle cx="796" cy="232" r="4.5" fill="{green}"/><circle cx="868" cy="232" r="4" fill="#ffffff" stroke="{INK}" stroke-width="1.8"/>')
    f.text("Estimate", 804, 237, 13, 400, INK, "start")
    f.text("Real", 877, 237, 13, 400, INK, "start")
    f.box(776, 262, 168, 94, "output", "In the app", ("next stop, arrival time", "or \u201cGPS lost\u201d"))

    f.legend(("input", "Input"), ("process", "Processing"), ("model", "Model"), ("output", "Output"))
    f.text("All pictures show simulated data", 944, 414, 13.5, 400, QUIET, "end")
    f.save("Position pipeline", "GPS is matched to the bus route and phone motion becomes standing or moving. A Kalman filter "
           "combines them into metres along the road, which gives a position on the map with its uncertainty.")


if __name__ == "__main__":
    main()
