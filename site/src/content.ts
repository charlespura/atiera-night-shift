// Every word on the page, in both languages. Edit here; the components only lay it out.

export type Lang = 'en' | 'fil'

export type RoomStatus = 'vacant' | 'occupied' | 'outOfOrder'
export interface Room {
  no: string
  status: RoomStatus
  guest: string
  note: string
  line: string
}

export interface Content {
  langName: string
  skip: string
  nav: { cameras: string; desk: string; nights: string; source: string; download: string; clock: string; language: string }
  hero: { hook: [string, string]; about: string; trailer: string; otherComputers: string; send: string; sent: string; alt: string }
  download: { windows: string; mac: string; soon: string }
  story: { title: string; body: string[]; note: { heading: string; lines: string[]; signed: string }; trailerLabel: string }
  cameras: {
    title: string
    body: string
    names: [string, string, string, string]
    people: string
    motion: string
    lost: string
    reconnect: string
    after: string
    pick: string
    live: (cam: number, name: string, people: number) => string
  }
  desk: {
    title: string
    body: string
    origin: { before: string; link: string; after: string }
    board: string
    floor: string
    status: Record<RoomStatus, string>
    guest: string
    remarks: string
    empty: string
    calling: string
    answer: string
    hangUp: string
    call: string[]
    rooms: Room[]
  }
  nights: {
    title: string
    body: string
    night: string
    pick: string
    list: { date: string; text: string; alt: string }[]
  }
  checkin: {
    title: string
    windows: { name: string; steps: string[] }
    mac: { name: string; steps: string[] }
    why: string
    controls: { title: string; keys: [string, string][] }
    early: { before: string; link: string; after: string }
    alt: string
  }
  morning: {
    title: string
    body: string[]
    projects: { name: string; href: string; text: string }[]
    links: { source: string; portfolio: string }
    credits: { before: string; license: string; after: string; assets: string }
    alt: string
  }
}

const REPO = 'https://github.com/charlespura/atiera-night-shift'
export const LINKS = {
  repo: REPO,
  issues: `${REPO}/issues`,
  assets: 'https://github.com/KhronosGroup/glTF-Sample-Assets',
  ccby: 'https://creativecommons.org/licenses/by/4.0/',
  portfolio: 'https://www.charlespura.com/',
  atiera: 'https://github.com/charlespura/Atiera-Hotel-And-Restaurant',
  cctv: 'https://github.com/charlespura/CCtvmonitoring',
}

const en: Content = {
  langName: 'English',
  skip: 'Skip to the download',
  nav: { cameras: 'Cameras', desk: 'Front desk', nights: 'Nights', source: 'Source code', download: 'Download', clock: 'Time in the game', language: 'Language' },
  hero: {
    hook: ['Room D106 is out of order.', 'At 12:13 AM, it calls the front desk.'],
    about: 'A free first-person horror game for Windows and Mac, in English or Filipino. Three nights, two endings.',
    trailer: 'Watch the trailer',
    otherComputers: 'You need a Windows PC or a Mac to play.',
    send: 'Send the link to my computer',
    sent: 'Link copied',
    alt: 'The ATIÉRA Hotel hallway at night, lit by wall lamps, with a green exit light at the far end.',
  },
  download: { windows: 'Download for Windows', mac: 'Download for Mac', soon: 'Download opens soon' },
  story: {
    title: 'You have the front desk until six.',
    body: [
      'You are the night auditor at the ATIÉRA Hotel. It is raining, four rooms are occupied, and the evening shift has left you a note.',
      'Clock in, answer the phone, walk the hallway, and watch the cameras. When the night is over, another one is waiting.',
    ],
    note: {
      heading: 'Endorsement, PM shift',
      lines: [
        'Charles,',
        'All good tonight. Four rooms occupied on the ground floor.',
        "D106 is still out of order, waiting for aircon parts. Don't sell it, even if we're fully booked.",
        "If D106 calls, do not answer. Engineering says it's just a faulty line.",
      ],
      signed: 'Mika',
    },
    trailerLabel: 'Trailer for ATIÉRA: Night Shift',
  },
  cameras: {
    title: 'The cameras count people. You are the only one on duty.',
    body: 'Switch between the four cameras and follow the number.',
    names: ['Lobby', 'Hallway', 'D106 door', 'Security'],
    people: 'PEOPLE',
    motion: 'MOTION: CAM',
    lost: 'Signal lost',
    reconnect: 'Reconnect the cameras',
    after: 'Camera 4 is this room.',
    pick: 'Choose a camera',
    live: (cam, name, people) => `Camera ${cam}, ${name}. People: ${people}.`,
  },
  desk: {
    title: 'D106 is on the line.',
    body: 'Pick a room on the board to see who is staying.',
    origin: {
      before: 'The board is based on ',
      link: 'ATIERA Hotel & Restaurant',
      after: ', a hotel system I built. In its demo data, D106 really is out of order.',
    },
    board: 'Room status',
    floor: 'Floor 1',
    status: { vacant: 'Vacant ready', occupied: 'Occupied', outOfOrder: 'Out of order' },
    guest: 'Guest',
    remarks: 'Note',
    empty: 'None',
    calling: 'D106 is calling',
    answer: 'Answer',
    hangUp: 'Hang up',
    call: ['“Front desk, good evening.”', '“…It’s still dripping.”', '“Please have it fixed. I can’t sleep.”'],
    rooms: [
      { no: 'D101', status: 'vacant', guest: '', note: 'Cleaning: Inspected', line: 'D101 is vacant. Locked.' },
      { no: 'D102', status: 'occupied', guest: 'John Miller', note: 'Leaves tomorrow', line: 'Mr. Miller is asleep.' },
      { no: 'D103', status: 'occupied', guest: 'Ivy Gonzales', note: 'Leaves tomorrow', line: 'Locked. It’s quiet inside.' },
      { no: 'D104', status: 'occupied', guest: 'Liza Garcia', note: 'Leaves in two days', line: 'There’s a guest inside. I shouldn’t disturb them.' },
      { no: 'D105', status: 'occupied', guest: 'Carlo Dela Cruz', note: 'Leaves tomorrow', line: 'Locked. The lights are off inside.' },
      { no: 'D106', status: 'outOfOrder', guest: '', note: 'Aircon leak, waiting for parts', line: 'There shouldn’t be anyone in D106.' },
    ],
  },
  nights: {
    title: 'Three nights. The way up opens one at a time.',
    body: 'Finish a night and the next one opens. The game remembers how far you got, so you can stop at any morning.',
    night: 'Night',
    pick: 'Choose a night',
    list: [
      { date: 'December 23', text: 'Room D106 is out of order. It calls the front desk anyway.', alt: 'The elevator opens on the ground floor hallway, with blue carpet and lit wall lamps.' },
      { date: 'December 24', text: 'Christmas Eve, one floor up. Walk quietly.', alt: 'The elevator opens on the second floor: red carpet, green wallpaper, a parol, and a cart of towels.' },
      { date: 'December 25', text: 'Your last shift. How it ends is up to you.', alt: 'The elevator opens on a dark hallway. Only the exit sign is lit.' },
    ],
  },
  checkin: {
    title: 'Check in for the night',
    windows: {
      name: 'Windows',
      steps: ['Run the installer.', 'If Windows says the publisher is unknown, click More info, then Run anyway.', 'Tick Play now on the last page.'],
    },
    mac: {
      name: 'Mac',
      steps: ['Unzip the file and drag ATIERA Night Shift into Applications.', 'Open it. If macOS blocks it, go to System Settings, then Privacy & Security, and click Open Anyway.', 'Works on Apple silicon and Intel.'],
    },
    why: 'Your computer asks first because the game is not signed with a paid developer certificate.',
    controls: {
      title: 'Controls',
      keys: [
        ['W A S D', 'Walk'],
        ['Shift', 'Run'],
        ['C', 'Walk quietly'],
        ['E', 'Use, read, answer'],
        ['F', 'Flashlight'],
        ['Esc', 'Pause'],
      ],
    },
    early: { before: 'This is the full game, but not many computers have run it yet. If it is slow, set Graphics to Low in Settings. If something breaks, ', link: 'let me know', after: '.' },
    alt: 'Room D106 in the dark. The door is open and TV light spills into the hallway.',
  },
  morning: {
    title: 'How it was made',
    body: [
      'I’m Charles Pura, a full-stack developer from Quezon City. Night Shift is my first game. The idea and the direction are mine, and it’s built in Godot 4.8. Every picture on this page was taken inside the game.',
      'Two of my earlier projects ended up inside the hotel.',
    ],
    projects: [
      { name: 'ATIERA Hotel & Restaurant', href: LINKS.atiera, text: 'became the front desk system and its rooms.' },
      { name: 'CCTV Monitoring', href: LINKS.cctv, text: 'became the security cameras, with the same people counting.' },
    ],
    links: { source: 'Source code', portfolio: 'My portfolio' },
    credits: {
      before: 'Sofa and lamp by Eric Chadwick for Wayfair, plant by Eric Chadwick and Rico Cilliers for Darmstadt Graphics Group, used under ',
      license: 'CC BY 4.0',
      after: '. Chairs and flowers are public domain. All from the ',
      assets: 'Khronos sample assets',
    },
    alt: 'The hotel lobby in morning light, seen from behind the front desk.',
  },
}

const fil: Content = {
  langName: 'Filipino',
  skip: 'Lumaktaw sa download',
  nav: { cameras: 'Mga camera', desk: 'Front desk', nights: 'Mga gabi', source: 'Source code', download: 'I-download', clock: 'Oras sa laro', language: 'Wika' },
  hero: {
    hook: ['Out of order ang D106.', 'Pero 12:13 AM, tumawag ito sa front desk.'],
    about: 'Libreng first-person horror game para sa Windows at Mac, sa English o Filipino. Tatlong gabi, dalawang wakas.',
    trailer: 'Panoorin ang trailer',
    otherComputers: 'Kailangan mo ng Windows PC o Mac para malaro ito.',
    send: 'Ipadala ang link sa computer ko',
    sent: 'Nakopya ang link',
    alt: 'Ang hallway ng ATIÉRA Hotel sa gabi, may mga ilaw sa dingding at berdeng exit sign sa dulo.',
  },
  download: { windows: 'I-download para sa Windows', mac: 'I-download para sa Mac', soon: 'Malapit nang mabuksan' },
  story: {
    title: 'Sa iyo ang front desk hanggang alas-sais.',
    body: [
      'Ikaw ang night auditor ng ATIÉRA Hotel. Umuulan, apat na kuwarto ang occupied, at may iniwang sulat ang PM shift.',
      'Mag-clock in, sagutin ang telepono, lakarin ang hallway, at bantayan ang mga camera. Pagkatapos ng gabi, may isa pang naghihintay.',
    ],
    note: {
      heading: 'Endorsement, PM shift',
      lines: [
        'Charles,',
        'Okay naman lahat. Apat ang occupied sa ground floor.',
        'D106 out of order pa rin, hinihintay ang parts ng aircon. Huwag bebentahan kahit fully booked.',
        'Kung tumawag ang D106, huwag mo nang sagutin. Sira lang daw ang linya sabi ng engineering.',
      ],
      signed: 'Mika',
    },
    trailerLabel: 'Trailer ng ATIÉRA: Night Shift',
  },
  cameras: {
    title: 'Binibilang ng mga camera ang tao. Ikaw lang ang naka-duty.',
    body: 'Magpalipat-lipat sa apat na camera at sundan ang bilang.',
    names: ['Lobby', 'Hallway', 'Pinto ng D106', 'Security'],
    people: 'PEOPLE',
    motion: 'MOTION: CAM',
    lost: 'Nawala ang signal',
    reconnect: 'Ikonekta ulit ang mga camera',
    after: 'Ang camera 4 ay ang kuwartong ito.',
    pick: 'Pumili ng camera',
    live: (cam, name, people) => `Camera ${cam}, ${name}. Bilang ng tao: ${people}.`,
  },
  desk: {
    title: 'Tumatawag ang D106.',
    body: 'Pumili ng kuwarto para makita kung sino ang naka-check in.',
    origin: {
      before: 'Hango ang board sa ',
      link: 'ATIERA Hotel & Restaurant',
      after: ', isang hotel system na ginawa ko. Sa demo data nito, out of order talaga ang D106.',
    },
    board: 'Room status',
    floor: 'Floor 1',
    status: { vacant: 'Vacant ready', occupied: 'Occupied', outOfOrder: 'Out of order' },
    guest: 'Guest',
    remarks: 'Note',
    empty: 'Wala',
    calling: 'Tumatawag ang D106',
    answer: 'Sagutin',
    hangUp: 'Ibaba',
    call: ['“Front desk, good evening po.”', '“…Tumutulo pa rin po.”', '“Pakiayos naman. Hindi po ako makatulog.”'],
    rooms: [
      { no: 'D101', status: 'vacant', guest: '', note: 'Cleaning: Inspected', line: 'Bakante ang D101. Naka-lock.' },
      { no: 'D102', status: 'occupied', guest: 'John Miller', note: 'Aalis bukas', line: 'Tulog na si Mr. Miller.' },
      { no: 'D103', status: 'occupied', guest: 'Ivy Gonzales', note: 'Aalis bukas', line: 'Naka-lock. Tahimik sa loob.' },
      { no: 'D104', status: 'occupied', guest: 'Liza Garcia', note: 'Aalis sa makalawa', line: 'May tao sa loob. Hindi ko dapat istorbohin.' },
      { no: 'D105', status: 'occupied', guest: 'Carlo Dela Cruz', note: 'Aalis bukas', line: 'Naka-lock. Patay na ang ilaw sa loob.' },
      { no: 'D106', status: 'outOfOrder', guest: '', note: 'Aircon leak, waiting for parts', line: 'Dapat walang tao sa D106.' },
    ],
  },
  nights: {
    title: 'Tatlong gabi sa iisang hotel.',
    body: 'Kapag natapos mo ang isang gabi, magbubukas ang susunod. Tanda ng laro kung hanggang saan ka na, kaya puwede kang tumigil sa kahit anong umaga.',
    night: 'Gabi',
    pick: 'Pumili ng gabi',
    list: [
      { date: 'Disyembre 23', text: 'Out of order ang D106. Pero tumatawag pa rin ito sa front desk.', alt: 'Bumukas ang elevator sa hallway ng ground floor, may asul na carpet at mga ilaw sa dingding.' },
      { date: 'Disyembre 24', text: 'Noche Buena, isang palapag pataas. Dahan-dahan sa paglakad.', alt: 'Bumukas ang elevator sa ikalawang palapag: pulang carpet, berdeng wallpaper, isang parol, at cart ng mga tuwalya.' },
      { date: 'Disyembre 25', text: 'Ang huling shift mo. Ikaw ang bahala kung paano ito magwawakas.', alt: 'Bumukas ang elevator sa madilim na hallway. Exit sign lang ang may ilaw.' },
    ],
  },
  checkin: {
    title: 'Mag-check in ngayong gabi',
    windows: {
      name: 'Windows',
      steps: ['Patakbuhin ang installer.', 'Kung sabihin ng Windows na unknown ang publisher, i-click ang More info, tapos Run anyway.', 'I-check ang Play now sa huling page.'],
    },
    mac: {
      name: 'Mac',
      steps: ['I-unzip ang file at i-drag ang ATIERA Night Shift sa Applications.', 'Buksan ito. Kung harangin ng macOS, pumunta sa System Settings, tapos Privacy & Security, at i-click ang Open Anyway.', 'Gumagana sa Apple silicon at Intel.'],
    },
    why: 'Nagtatanong muna ang computer mo dahil walang bayad na developer certificate ang laro.',
    controls: {
      title: 'Mga pindutan',
      keys: [
        ['W A S D', 'Maglakad'],
        ['Shift', 'Tumakbo'],
        ['C', 'Tahimik na lakad'],
        ['E', 'Gamitin, basahin, sagutin'],
        ['F', 'Flashlight'],
        ['Esc', 'Pause'],
      ],
    },
    early: { before: 'Buo na ang laro, pero kaunting computer pa lang ang nakasubok nito. Kung mabagal, ilagay sa Low ang Graphics sa Settings. Kung may masira, ', link: 'sabihan mo ako', after: '.' },
    alt: 'Ang D106 sa dilim. Bukas ang pinto at lumalabas ang ilaw ng TV sa hallway.',
  },
  morning: {
    title: 'Paano ito ginawa',
    body: [
      'Ako si Charles Pura, full-stack developer mula sa Quezon City. Ito ang una kong game. Akin ang ideya at direksiyon nito, at binuo ito sa Godot 4.8. Lahat ng larawan sa page na ito ay kinuha sa loob mismo ng laro.',
      'Dalawa sa mga nauna kong project ang napunta sa loob ng hotel.',
    ],
    projects: [
      { name: 'ATIERA Hotel & Restaurant', href: LINKS.atiera, text: 'ang naging front desk system at mga kuwarto.' },
      { name: 'CCTV Monitoring', href: LINKS.cctv, text: 'ang naging mga security camera, kasama ang pagbilang ng tao.' },
    ],
    links: { source: 'Source code', portfolio: 'Portfolio ko' },
    credits: {
      before: 'Ang sofa at lampara ay gawa ni Eric Chadwick para sa Wayfair, at ang halaman ay kina Eric Chadwick at Rico Cilliers para sa Darmstadt Graphics Group, sa ilalim ng ',
      license: 'CC BY 4.0',
      after: '. Public domain ang mga upuan at bulaklak. Lahat ay galing sa ',
      assets: 'Khronos sample assets',
    },
    alt: 'Ang lobby ng hotel sa umaga, tanaw mula sa likod ng front desk.',
  },
}

export const CONTENT: Record<Lang, Content> = { en, fil }
