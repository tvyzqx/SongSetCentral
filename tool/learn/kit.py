CARDS, PROBLEMS = [], []


def card(id, area, level, title, gist, text, steps, mistake, myth, sign, go=(), sound=None, pic=None, care=None, legend=None):
    CARDS.append(dict(id=id, area=area, level=level, title=title, gist=gist, text=text, steps=steps,
                      mistake=mistake, myth=myth, sign=sign, go=list(go), sound=sound, pic=pic, care=care, legend=legend))


def problem(id, area, title, first, cards):
    PROBLEMS.append(dict(id=id, area=area, title=title, first=first, cards=cards))
