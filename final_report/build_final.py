"""Combine the four phase reports into one final report.

Run from final_report/:   python3 build_final.py
Then build:               latexmk -pdf Acrobot_Final_Report.tex

Each phase stays the source of truth in its own folder; this script only
stitches them together. Re-run it whenever a phase changes.
"""
from pathlib import Path

ROOT = Path(__file__).parent
P1 = ROOT / "phase1" / "Acrobot_Phase1_Report.tex"
P2 = ROOT / "phase2" / "Acrobot_Phase2_Report.tex"
P3 = ROOT / "phase3" / "phase_3_report.tex"
P4 = ROOT / "phase4" / "phase_4_report.tex"
OUT = ROOT / "Acrobot_Final_Report.tex"


def read(p):
    return p.read_text(encoding="utf8")


def between(text, start, end):
    i = text.index(start)
    j = text.index(end, i)
    return text[i:j]


def body(text, first_section):
    """Everything from the phase's first \\section up to \\end{document}."""
    return between(text, first_section, "\\end{document}").rstrip() + "\n"


def header(title):
    return "\\fancyhead[R]{\\small %s}\n" % title


p1 = read(P1)

# Preamble: Phase 1's, plus the caption types from Phases 3-4 and a search
# path so each phase's "figures/..." paths still resolve.
pre = p1[: p1.index("\\begin{document}")]
cap = "\\usepackage[font=small,labelfont=bf,labelsep=period]{caption}\n"
assert cap in pre
pre = pre.replace(
    cap,
    cap
    + "\\DeclareCaptionType{termout}[Output][List of outputs]\n"
    + "\\DeclareCaptionType{flowchart}[Flowchart][List of flowcharts]\n"
    + "\\graphicspath{{phase1/}{phase2/}{phase3/}{phase4/}}\n",
)
old_head = "\\fancyhead[R]{\\small Phase 1: Modelling}"
assert old_head in pre
pre = pre.replace(old_head, "\\fancyhead[R]{\\small Final report}")
old_left = "\\fancyhead[L]{\\small Analysis and Control of the Acrobot}"
assert old_left in pre
pre = pre.replace(old_left, "\\fancyhead[L]{\\small Self-Balancing Acrobot}")
# Number figures, tables, Outputs, the flowchart and equations by phase
# (section): Figure 2.3 is the third figure of Phase 2.
pre += "".join("\\counterwithin{%s}{section}\n" % c
               for c in ("figure", "table", "termout", "flowchart", "equation"))
# Let floats move so pages are not left half empty, and allow fuller pages.
pre += ("\\renewcommand{\\topfraction}{0.9}\n"
        "\\renewcommand{\\bottomfraction}{0.8}\n"
        "\\renewcommand{\\textfraction}{0.07}\n"
        "\\renewcommand{\\floatpagefraction}{0.8}\n"
        "\\setcounter{topnumber}{3}\n"
        "\\setcounter{totalnumber}{5}\n")


names = between(p1, "\\begin{tabular}{ll}", "\\end{tabular}") + "\\end{tabular}\n"

title = (
    "\\begin{titlepage}\n"
    "\\thispagestyle{empty}\n"
    "\\begin{tikzpicture}[remember picture,overlay]\n"
    "\\node[opacity=0.25,inner sep=0] at (current page.center)\n"
    "  {\\includegraphics[width=\\paperwidth]{cover/background.png}};\n"
    "\\end{tikzpicture}\n"
    "\\centering\n"
    "\\vspace*{1.5cm}\n"
    "\\makebox[\\textwidth]{\\fontfamily{pag}\\fontsize{30}{36}\\bfseries\\selectfont SYSTEMS THINKING}\\par\n"
    "\\vspace{-0.35cm}\n"
    "\\makebox[\\textwidth]{\\fontfamily{pag}\\fontsize{30}{36}\\bfseries\\selectfont COURSE PROJECT 2026}\\par\n"
    "\\vspace{1cm}\n"
    "{\\huge Self-Balancing Acrobot\\par}\n"
    "\\vspace{1.2cm}\n"
    "{\\fontfamily{pag}\\fontsize{20}{24}\\bfseries\\selectfont Team NR\\par}\n"
    "\\vspace{0.6cm}\n"
    "{\\Large\\setstretch{1.3}\n" + names + "}\n"
    "\\vspace{1.5cm}\n\n"
    "\\includegraphics[width=0.75\\textwidth]{cover/meme.png}\n"
    "\\vfill\n"
    "\\end{titlepage}\n"
)

intro_p1 = between(p1, "\\section*{Introduction}", "\\clearpage\n\\appendix")
i = intro_p1.index("\\section{Phase 1")
intro, phase1 = intro_p1[:i], intro_p1[i:]
# The introduction comes before Phase 1, so its one table is left unnumbered;
# everything from Phase 1 on is numbered by phase (Figure 2.3, Table 3.1, ...).
for old, new in (("(Table~\\ref{tab:phases})", "(see the table below)"),
                 ("\\caption{Phases of the project.}\n\\label{tab:phases}",
                  "\\caption*{Phases of the project.}")):
    assert old in intro, old
    intro = intro.replace(old, new)
appendix = p1[p1.index("\\clearpage\n\\appendix"): p1.index("\\end{document}")]

phase2 = body(read(P2), "\\section{Phase 2")
phase3 = body(read(P3), "\\section{Phase 3")
phase4 = body(read(P4), "\\section{Phase 4")
k = phase4.index("\\section{Conclusion}")
phase4, conclusion = phase4[:k], phase4[k:]

def banner(n):
    """Big PHASE n heading at the top of the phase's first page."""
    return ("{\\centering\\fontfamily{pag}\\fontsize{40}{48}\\bfseries\\selectfont "
            "PHASE %d\\par}\n\\vspace{1cm}\n\n" % n)


def floats_free(text):
    """Swap [H] (here, always) for [htbp] so LaTeX can fill pages."""
    for env in ("figure", "table", "termout", "flowchart"):
        text = text.replace("\\begin{%s}[H]" % env, "\\begin{%s}[htbp]" % env)
    return text


the_end = (
    "\\clearpage\n"
    "\\thispagestyle{empty}\n"
    "\\begin{tikzpicture}[remember picture,overlay]\n"
    "\\node[opacity=0.25,inner sep=0] at (current page.center)\n"
    "  {\\includegraphics[width=\\paperwidth]{cover/background.png}};\n"
    "\\end{tikzpicture}\n"
    "\\begin{center}\n"
    "\\vspace*{2cm}\n"
    "{\\fontfamily{pag}\\fontsize{48}{56}\\bfseries\\selectfont THE END\\par}\n"
    "\\vspace{1.5cm}\n"
    "\\includegraphics[width=0.85\\textwidth]{cover/the_end.png}\n"
    "\\end{center}\n"
)

parts = [
    pre,
    "\\begin{document}\n\n",
    title,
    "\n{\\singlespacing\\tableofcontents}\n\\clearpage\n\n\\doublespacing\n\n",
    header("Introduction"), intro,
    "\\clearpage\n", header("Phase 1: Modelling"), banner(1), floats_free(phase1),
    "\\clearpage\n", header("Phase 2: Stability analysis"), banner(2), floats_free(phase2),
    "\\clearpage\n", header("Phase 3: Control around the equilibria"), banner(3), floats_free(phase3),
    "\\clearpage\n", header("Phase 4: Swing-up"), banner(4), floats_free(phase4),
    "\\clearpage\n", header("Conclusion"), floats_free(conclusion),
    header("Appendix"), appendix,
    the_end,
    "\\end{document}\n",
]
OUT.write_text(
    "% Generated by build_final.py from phase1-4. Edit the phase reports, not this file.\n"
    + "".join(parts),
    encoding="utf8",
)
print("wrote", OUT)
