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

# ---------------------------------------------------------------- IKALAWANG GABI
const NOTE2 := """ENDORSEMENT – PM SHIFT

Charles,

Merry Christmas! May natirang lumpia sa pantry.

Lumabas na guest ka raw sa D106. Bug lang siguro, ni-report ko na sa IT.

Dalawa lang ngayong gabi:
1. Mga tuwalya para sa D203. Nasa cart sa 2nd floor.
2. Headcount. Mali raw ang bilang ng sensor sa taas.

At huwag kang tatakbo sa 2nd floor pagkatapos ng alas-dos. Ayaw niya ng maingay.

– Mika"""

const TIMECARD := """ATIÉRA HOTEL
TIME CARD

Pangalan:  Ramon D.
Posisyon:  Night Auditor

Petsa:  Disyembre 23, 2001


IN:   11:58 PM

OUT:  ____________"""

const NIGHTLOG := """NIGHT LOG
Disyembre 23, 2001
Naka-duty: Ramon D.

12:20 AM  Tumawag ang D106. Tumutulo ang aircon.
12:41 AM  D106 ulit. Sabi ko, pagkatapos ng audit.
1:15 AM  D106. Basa na raw pati kama.
1:50 AM  D106. Pampito na. Hindi ko na sinagot.
2:58 AM  Panlabing-isa. Matagal. Tapos tumigil.

3:05 AM  Hindi tugma ang audit. May isang sobra.
3:09 AM  Chineck-out ko na lang ang D106 sa system. Tugma na.

6:00 AM  Walang lumabas sa D106.

Hindi ko siya pinuntahan."""

const TIMECARD_MINE := """ATIÉRA HOTEL
TIME CARD

Pangalan:  Charles Pura
Posisyon:  Night Auditor

Petsa:  Disyembre 24, 2026


IN:   12:00 AM

OUT:  ____________"""

const LOCKED2 := {
	"door_D101": "Bakante ang D101. Naka-lock.",
	"door_D102": "Nag-check out na si Mr. Miller kaninang umaga.",
	"door_D103": "Naka-lock. Bakante na.",
	"door_D104": "May tao sa loob. Hindi ko dapat istorbohin.",
	"door_D105": "Naka-lock. Bakante na.",
	"door_D201": "Bakante ang D201. Naka-lock.",
}

const ROOMS2 := [
	{"no": "D101", "status": "Vacant ready", "guest": "", "note": "Cleaning: Inspected"},
	{"no": "D102", "status": "Vacant ready", "guest": "", "note": "Checked out, 11:20 AM"},
	{"no": "D103", "status": "Vacant ready", "guest": "", "note": "Checked out, 10:05 AM"},
	{"no": "D104", "status": "Occupied", "guest": "Liza Garcia", "note": "Aalis bukas"},
	{"no": "D105", "status": "Vacant ready", "guest": "", "note": "Checked out, 9:40 AM"},
	{"no": "D106", "status": "Occupied", "guest": PLAYER_NAME, "note": "Walang check-out date", "checked_in": "Disyembre 24, 12:00 AM", "by": PLAYER_NAME},
	{"no": "D201", "status": "Vacant ready", "guest": "", "note": "Cleaning: Inspected"},
	{"no": "D202", "status": "Occupied", "guest": "Paolo Reyes", "note": "Aalis sa makalawa"},
	{"no": "D203", "status": "Occupied", "guest": "Rey Fernandez", "note": "Humihingi ng tuwalya"},
	{"no": "D204", "status": "Occupied", "guest": "Bea Navarro", "note": "Reklamo: may naglalakad sa hallway"},
	{"no": "D205", "status": "Out of order", "guest": "", "note": "Ginagamit na bodega"},
]

# ---------------------------------------------------------------- HULING GABI
const NOTE3 := """ENDORSEMENT – NIGHT SHIFT

Mika,

Okay naman lahat. Tugma ang audit.

D106, huwag n’yo nang pansinin.

Kung tumawag ang D106, HUWAG NA NINYONG SAGUTIN. Sira lang ang linya.

– Charles"""

const NOTE_END := """ENDORSEMENT – NIGHT SHIFT

Mika,

Okay na ang lahat.

D106, naayos na ang aircon. Puwede na ulit ibenta.

Kung may tumawag, kahit anong oras, SAGUTIN N’YO. Tapos puntahan n’yo.

Nakauwi na si Ms. Elena.

Uuwi na rin ako.

– Charles"""

const ROOMS3 := [
	{"no": "D101", "status": "Vacant ready", "guest": "", "note": "Cleaning: Inspected"},
	{"no": "D102", "status": "Vacant ready", "guest": "", "note": "Cleaning: Inspected"},
	{"no": "D103", "status": "Vacant ready", "guest": "", "note": "Cleaning: Inspected"},
	{"no": "D104", "status": "Vacant ready", "guest": "", "note": "Cleaning: Inspected"},
	{"no": "D105", "status": "Vacant ready", "guest": "", "note": "Cleaning: Inspected"},
	{"no": "D106", "status": "Vacant ready", "guest": "", "note": "Checked out, 6:00 AM"},
]
