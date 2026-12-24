"""The twenty faces. Each fixes a head shape, skin, hair, brow and beard.

mix is (african, asian, caucasian). hair names a MakeHuman hair asset or None. fade paints
short stubble on the scalp. beard runs 0 (clean) to 1 (full). mat picks a hair colour family.
"""


def _look(mix, skin, tone, hair, brow, fade=0.0, beard=0.0, old=0.0, **face):
    return {"mix": mix, "skin": skin, "tone": tone, "hair": hair, "brow": brow, "fade": fade, "beard": beard, "old": old, "face": face}


AF, AS, CA = "african", "asian", "caucasian"
LOOKS = [
    _look((0, 0, 1), CA, 1.0, "short02", 1, beard=0.25, nose_hump=0.5, chin_width=0.4),
    _look((1, 0, 0), AF, 1.0, None, 9, fade=0.95, beard=0.3, chin_width=0.3),
    _look((0, 1, 0), AS, 1.0, "short04", 3, jaw=-0.2),
    _look((0, .1, .9), CA, .93, "short04", 9, beard=0.8, nose_wide=0.3, brow_low=0.4),
    _look((.6, 0, .4), AF, 1.45, "afro01", 4, beard=0.15, nose_hump=-.2),
    _look((0, 0, 1), CA, 1.03, "short01", 12, old=.15, chin_width=-.3, nose_long=.4),
    _look((1, 0, 0), AF, .85, None, 8, fade=0.8, beard=.75, old=.2, cheek=.4),
    _look((.15, .1, .75), CA, .84, "short01", 9, beard=.5, nose_hump=.7),
    _look((0, .9, .1), AS, .96, "short01", 1, cheek=.4),
    _look((0, 0, 1), CA, .98, None, 5, fade=.9, beard=.6, old=.3, chin_width=.5, brow_low=.4),
    _look((.8, 0, .2), AF, 1.2, "afro01", 9, beard=0.0, cheek=-.2),
    _look((.3, .3, .4), CA, .76, "short02", 8, beard=.3, nose_wide=.4),
    _look((0, 1, 0), AS, .9, None, 9, fade=.85, beard=.1, chin_width=.4),
    _look((0, 0, 1), CA, 1.05, "short04", 4, old=.05, nose_long=-.4, cheek=.2),
    _look((.5, .1, .4), AF, 1.7, "short01", 1, beard=.35, jaw=.3),
    _look((1, 0, 0), AF, 1.1, None, 4, fade=.6, beard=0.0, nose_long=.2),
    _look((0, .2, .8), CA, .9, "short02", 12, beard=.95, old=.25, nose_wide=.3),
    _look((.1, .7, .2), AS, .85, "short02", 8, beard=.2, nose_hump=.3),
    _look((0, 0, 1), CA, .95, "short01", 3, beard=.1, chin_width=-.2, cheek=-.4),
    _look((.7, .2, .1), AF, 1.35, None, 1, fade=.95, beard=.5, chin_width=.4),
]

# Friendly name: [(target, weight)], both cheeks and sides together.
SHAPES = {
    "nose_hump": ["nose/nose-hump-incr"], "nose_wide": ["nose/nose-width2-incr", "nose/nose-width3-incr"],
    "nose_long": ["nose/nose-scale-vert-incr"], "chin_width": ["chin/chin-width-incr", "chin/chin-bones-incr"],
    "jaw": ["chin/chin-prognathism-incr"], "cheek": ["cheek/l-cheek-bones-incr", "cheek/r-cheek-bones-incr"],
    "brow_low": ["eyebrows/eyebrows-trans-down"],
}
