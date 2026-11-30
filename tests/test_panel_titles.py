"""Static limits for control titles in the UPS_analysis panel macro.

Igor Pro 8 rejects a TitleBox title= longer than 100 bytes ("string too long")
and other control titles longer than 255 bytes. IPT does not check either.
"""

import re
import unittest
from pathlib import Path

SOURCE = Path(__file__).resolve().parent.parent / "Macro_VersaProbe.ipf"
TITLE = re.compile(r'^\s*(\w+) (\w+),.*\btitle="((?:[^"\\]|\\.)*)"')
ESCAPES = {"\\\\": "\\", "\\r": "\r", "\\n": "\n", "\\t": "\t", '\\"': '"'}


def igor_bytes(literal):
    """Byte length of an Igor string literal after escape processing."""
    text = re.sub(r"\\.", lambda m: ESCAPES.get(m.group(0), m.group(0)), literal)
    return len(text.encode("utf-8"))


def panel_titles():
    source = SOURCE.read_text(encoding="utf-8")
    start = source.index("Window UPS_analysis() : Panel")
    end = source.index("EndMacro", start)
    for line in source[start:end].splitlines():
        match = TITLE.match(line)
        if match:
            yield match.group(1), match.group(2), igor_bytes(match.group(3))


class PanelTitleLimitTests(unittest.TestCase):
    def test_panel_has_titles(self):
        self.assertGreater(len(list(panel_titles())), 10)

    def test_titles_within_igor_limits(self):
        for kind, name, size in panel_titles():
            limit = 100 if kind == "TitleBox" else 255
            with self.subTest(control=name):
                self.assertLessEqual(size, limit, f"{kind} {name} title is {size} bytes")

    def test_single_userdata_per_command(self):
        # Igor rejects a second userdata keyword in one command ("can be used only once").
        for number, line in enumerate(SOURCE.read_text(encoding="utf-8").splitlines(), 1):
            if line.lstrip().startswith("//"):
                continue
            with self.subTest(line=number):
                self.assertLessEqual(line.count("userdata("), 1, line.strip())

    def test_no_indexing_of_structure_members(self):
        # Igor reports "Expected string expression" for e.g. pa.ctrlName[1].
        pattern = re.compile(r"\b[A-Za-z_]\w*\.[A-Za-z_]\w*\[")
        for number, line in enumerate(SOURCE.read_text(encoding="utf-8").splitlines(), 1):
            code = line.split("//", 1)[0]
            if '"' in code:
                code = re.sub(r'"(?:[^"\\]|\\.)*"', '""', code)
            with self.subTest(line=number):
                self.assertIsNone(pattern.search(code), line.strip())

    def test_no_tool_palette_toggling(self):
        # ShowTools/HideTools moves graph windows sideways on macOS and breaks the layout.
        for number, line in enumerate(SOURCE.read_text(encoding="utf-8").splitlines(), 1):
            code = line.split("//", 1)[0]
            with self.subTest(line=number):
                self.assertNotRegex(code, r"\b(ShowTools|HideTools)\b", line.strip())

    def test_escape_counting(self):
        self.assertEqual(igor_bytes(r"a\rb"), 3)
        self.assertEqual(igor_bytes(r"E\\Bg\\M"), 6)
        self.assertEqual(igor_bytes("②"), 3)


if __name__ == "__main__":
    unittest.main()
