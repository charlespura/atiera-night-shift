class_name Kuwento
## Mga pangalan, sulat, at kuwarto. Kapag may binago kang Filipino na linya dito o sa night.gd,
## baguhin din ang kapares nito sa lang/en.po para tama rin ang English.

const PLAYER_NAME := "Charles Pura"
const PLAYER_ROLE := "Night Auditor"

const NOTE := """ENDORSEMENT – PM SHIFT

Charles,

Okay naman lahat. Apat ang occupied sa ground floor.

D106 out of order pa rin, hinihintay ang parts ng aircon. Huwag bebentahan kahit fully booked.

Kung tumawag ang D106, HUWAG MO NANG SAGUTIN. Sira lang daw ang linya sabi ng engineering.

– Mika"""

const REGCARD := """ATIÉRA HOTEL
REGISTRATION CARD

Room:  D106
Guest:  Elena R.
Check-in:  Disyembre 23
Check-out:  ____________

Remarks:
Tumutulo po ang aircon.
Pakiayos naman.
Pakiayos naman.
Pakiayos naman."""

const LOCKED := {
	"door_D101": "Bakante ang D101. Naka-lock.",
	"door_D102": "Tulog na si Mr. Miller.",
	"door_D103": "Naka-lock. Tahimik sa loob.",
	"door_D104": "May tao sa loob. Hindi ko dapat istorbohin.",
	"door_D105": "Naka-lock. Patay na ang ilaw sa loob.",
}

## Mga kuwarto sa ground floor, gaya ng demo data ng ATIÉRA.
const ROOMS := [
	{"no": "D101", "status": "Vacant ready", "guest": "", "note": "Cleaning: Inspected"},
	{"no": "D102", "status": "Occupied", "guest": "John Miller", "note": "Aalis bukas"},
	{"no": "D103", "status": "Occupied", "guest": "Ivy Gonzales", "note": "Aalis bukas"},
	{"no": "D104", "status": "Occupied", "guest": "Liza Garcia", "note": "Aalis sa makalawa"},
	{"no": "D105", "status": "Occupied", "guest": "Carlo Dela Cruz", "note": "Aalis bukas"},
	{"no": "D106", "status": "Out of order", "guest": "", "note": "Aircon leak, waiting for parts"},
]
