// Run from the repo root with the same dependencies as voices.mjs.
// node tools/radio.mjs ./path/to/kokoro [output directory] [take ID]
// Preserve cast IDs even when story lines move between scripts.
import fs from 'node:fs'
import { StyleTextToSpeech2Model, AutoTokenizer, RawAudio } from '@huggingface/transformers'
import { KokoroTTS } from 'kokoro-js'
// Use the full-precision model.onnx and kokoro-js 1.2.1.
const out = process.argv[3] || 'assets/voices'
fs.mkdirSync(out, { recursive: true })
const original = fs.readFileSync('assets/voices/cast.gd', 'utf8')
const cast = JSON.parse(original.slice(original.indexOf('{')))
const crew = fs.readFileSync('game/demo/crew_life.gd', 'utf8')
const model = new KokoroTTS(
  await StyleTextToSpeech2Model.from_pretrained(process.argv[2], {
    dtype: 'fp32',
    device: 'cpu',
    session_options: { intraOpNumThreads: 4, interOpNumThreads: 1 },
  }),
  await AutoTokenizer.from_pretrained(process.argv[2]),
)
// Kokoro v1 uses a 256-float style row per phoneme count. Hold the first
// half (timbre) constant across takes and vary the prosody half separately.
const profiles = {
  af_heart: [
    { af_heart: 0.41, af_sarah: 0.35, af_kore: 0.19, af_nicole: 0.05 },
    'af_sarah',
    'af_heart',
    'af_kore',
  ],
  am_echo: [{ am_echo: 0.66, am_liam: 0.34 }, 'am_echo', 'am_liam'],
  af_sarah: [{ af_sarah: 0.45, af_river: 0.55 }, 'af_river', 'af_sarah'],
  am_fenrir: [{ am_fenrir: 0.52, am_eric: 0.48 }, 'am_fenrir', 'am_eric'],
  am_onyx: [{ am_onyx: 0.7, am_echo: 0.3 }, 'am_onyx', 'am_echo'],
}
const bins = new Map()
function vector(name) {
  if (!bins.has(name)) {
    const raw = fs.readFileSync(new URL('../voices/' + name + '.bin', import.meta.resolve('kokoro-js')))
    bins.set(name, new Float32Array(raw.buffer, raw.byteOffset, raw.length / 4))
  }
  return bins.get(name)
}
const infer = model.model
let identity, delivery
model.model = (inputs) => {
  const offset = 256 * Math.min(509, inputs.input_ids.dims.at(-1) - 2)
  const v = inputs.style.data
  v.fill(0)
  for (const [name, w] of Object.entries(identity)) {
    const data = vector(name)
    for (let i = 0; i < 256; i++) v[i] += w * data[offset + i]
  }
  const lead = vector(delivery)
  for (let i = 128; i < 256; i++) v[i] = 0.28 * v[i] + 0.72 * lead[offset + i]
  return infer(inputs)
}
// Each beat has a pace, a pause in ms and a relative vocal level.
// Keep June's identity for the imitation in the woods.
const june = 'af_heart'
const takes = {
  june_84: [june, [.89, 240, .95, 'Forty-first summer.']],
  june_87: [june, [.91, 310, .95, 'Hey, Kid.'], [.96, 0, 1, 'If you can hear me, sound the horn.']],
  june_88: [june, [.83, 330, .91, 'Oh, thank God.'], [.89, 120, .92, 'I hear you.']],
  june_89: [june, [.91, 370, .92, 'Kid?'], [.92, 0, .94, 'Are you still there?']],
  june_90: [june, [1.04, 0, 1.09, "Don't let them cut the road."]],
  june_46: [
    june,
    [0.98, 320, 1, 'Fortieth summer.'],
    [0.91, 380, 0.86, 'Hey, kid.'],
    [0.96, 510, 0.94, "If Marge is running, I'm gone."],
    [1.04, 0, 1, "And you've got about a hundred questions."],
  ],
  june_47: [june, [1, 120, 1, 'Good. Hold onto them.'], [0.91, 0, 0.94, 'Go see the Ribs.']],
  june_48: [
    june,
    [1.09, 120, 1, 'Biscuit gets the passenger seat.'],
    [1.08, 200, 1, "Don't argue with him."],
    [0.94, 0, 0.82, 'I never won.'],
  ],
  june_49: [
    june,
    [1.08, 210, 1, 'Ninth summer.'],
    [1.12, 240, 1, 'Lou says the water came with the ship.'],
    [0.96, 0, 0.89, "She's right."],
  ],
  june_50: [
    june,
    [1.06, 190, 1, 'The ship and the whale came on the same water.'],
    [0.98, 0, 0.91, 'All of it at once.'],
  ],
  june_51: [
    june,
    [1.04, 290, 1, 'Somebody chose how much water to send.'],
    [0.97, 0, 0.93, "Doesn't anybody ever wonder who?"],
  ],
  june_52: [
    june,
    [0.97, 180, 0.95, 'Fortieth summer.'],
    [1.07, 110, 1, "If you're on the Kettle, stay on the pink."],
    [1.12, 0, 1.06, "And don't look at the Horn Tree, Dot!"],
  ],
  june_53: [
    june,
    [0.94, 240, 0.91, 'Kid?'],
    [0.96, 200, 0.96, 'Look after her.'],
    [1.03, 0, 0.87, "She'll say she doesn't need it."],
  ],
  june_54: [
    june,
    [1.03, 200, 1, 'And the girl who hangs round the garage?'],
    [0.97, 550, 0.95, "She's not from where she says."],
    [0.87, 0, 0.76, 'Neither am I.'],
  ],
  transmission_13: [
    june,
    [0.92, 340, 0.84, "Kid? It's cold out here."],
    [0.91, 0, 0.88, 'Can you stop a minute?'],
  ],
  transmission_43: ['am_echo', [1.09, 240, 1, 'Old Marge? Is that you?'], [0.92, 0, 0.91, "Where's June?"]],
  fm_relay: [
    'af_sarah',
    [1.04, 130, 1, 'Relay Six to all posts.'],
    [0.96, 260, 0.94, 'No beds left.'],
    [0.97, 0, 0.88, 'Leave the porch light on for stragglers.'],
  ],
  fm_north: [
    'am_fenrir',
    [1.13, 180, 1, 'Anyone north of the pink, keep your lamps on!'],
    [0.94, 0, 0.9, 'They move when it goes dark.'],
  ],
  fm_patrol: [
    'am_onyx',
    [1.03, 130, 1, 'Patrol Nine.'],
    [1.11, 60, 1, 'Find the girl in the yellow coat.'],
    [1.04, 270, 0.96, 'Collect her radio.'],
    [0.94, 0, 0.88, 'No witnesses.'],
  ],
}
// Compare the voiced parts of the take in semitones. A normalized
// autocorrelation peak at a plausible vocal period suppresses unvoiced frames.
function contour(a) {
  const hz = []
  for (let i = 0; i + 1440 < a.length; i += 480) {
    let power = 0
    for (let k = 0; k < 960; k += 6) power += a[i + k] ** 2
    if (power < 0.04) continue
    let best = 0.5,
      lag = 0
    for (let d = 11; d <= 57; d++) {
      let corr = 0,
        other = 0
      for (let k = 0; k < 960; k += 6) {
        const b = a[i + k + 6 * d]
        corr += a[i + k] * b
        other += b * b
      }
      const r = corr / Math.sqrt(power * other) - 0.002 * d
      if (r > best) {
        best = r
        lag = d
      }
    }
    if (lag) hz.push(4000 / lag)
  }
  const median = (v) => v.slice().sort((a, b) => a - b)[v.length >> 1]
  const semis = (x, y) => 12 * Math.log2(x / y)
  if (hz.length < 5) throw Error('Too few voiced frames')
  const fifth = Math.max(2, Math.round(hz.length / 5))
  const end = semis(median(hz.slice(-fifth)), median(hz.slice(0, fifth)))
  const mid = median(hz)
  hz.sort((a, b) => a - b)
  const range = semis(hz[Math.floor(hz.length * 0.85)], hz[Math.floor(hz.length * 0.15)])
  return { mid, range, end }
}
function analyse(a) {
  let l = 0,
    r = a.length
  while (l < r && Math.abs(a[l]) < 0.003) l++
  while (r > l && Math.abs(a[r - 1]) < 0.003) r--
  if (r - l < 3600 || !a.every(Number.isFinite)) throw Error('Invalid audio')
  const signal = a.slice(Math.max(0, l - 1440), Math.min(a.length, r + 3840))
  return { signal, seconds: (r - l) / 24000, ...contour(signal) }
}
// Desired pitch movement and final inflection by beat. A narrow contour
// suits the flat command on patrol and the imitation in the woods.
const direction = {
  june_84: [[4,-3]], june_87: [[5,1],[6,-2]], june_88: [[8,-5],[5,-2]],
  june_89: [[5,3],[6,3]], june_90: [[9,-3]],
  june_46: [
    [4, -2],
    [6, 1],
    [4, -4],
    [6, -1],
  ],
  june_47: [
    [5, -1],
    [4, -2],
  ],
  june_48: [
    [7, 1],
    [7, 1],
    [5, -3],
  ],
  june_49: [
    [5, 0],
    [7, 1],
    [5, -3],
  ],
  june_50: [
    [6, 1],
    [5, -3],
  ],
  june_51: [
    [6, 0],
    [8, 3],
  ],
  june_52: [
    [4, -2],
    [6, 1],
    [8, -3],
  ],
  june_53: [
    [5, 1],
    [5, -3],
    [6, -1],
  ],
  june_54: [
    [7, 3],
    [4, -2],
    [3, -4],
  ],
  transmission_13: [
    [3, -2],
    [4, 2],
  ],
  transmission_43: [
    [8, 4],
    [6, 2],
  ],
  fm_relay: [
    [4, -1],
    [4, -3],
    [5, -1],
  ],
  fm_north: [
    [8, 1],
    [5, -4],
  ],
  fm_patrol: [
    [3, -2],
    [4, -1],
    [3, -2],
    [2, -3],
  ],
}
function choose(options, id, i) {
  const [span, tail] = direction[id][i]
  const typical = options.map((o) => o.seconds).sort((a, b) => a - b)[1]
  for (const o of options) {
    o.cost =
      Math.abs(o.range - span) + 0.6 * Math.abs(o.end - tail) + 10 * Math.abs(Math.log(o.seconds / typical))
    if (id.startsWith('june_')) o.cost += Math.abs(o.mid - 181) / 21
  }
  options.sort((a, b) => a.cost - b.cost)
  // Keep the second summer slate brisk, and preserve the final consonant on "won".
  if (id === 'june_52' && i === 0) return options.find((o) => o.n === 2)
  if (id === 'june_48' && i === 2) return options.find((o) => o.n === 1)
  return options[0]
}
// Keep quiet ends of words intact. Only compress loud vowels, with fast
// attack and slower release, before soft peak limiting at the output.
function mix(samples, a, level, rate, pause) {
  let rms = 0
  for (const x of a) rms += x * x
  const gain = Math.min(4, 0.144 / Math.sqrt(rms / a.length))
  let base = 0,
    low = 0,
    env = 0
  for (let i = 0; i < a.length - 1; i += rate) {
    const j = Math.floor(i)
    const x = a[j] + (a[j + 1] - a[j]) * (i - j)
    base += 0.022 * (x - base)
    low += 0.77 * (x - low)
    const v = (low - base) * gain
    env += (Math.abs(v) - env) * (Math.abs(v) > env ? 0.016 : 0.00055)
    const comp = Math.min(1, Math.sqrt(0.28 / (env + 0.0001)))
    const fade = Math.min(1, i / 180, (a.length - i) / 360)
    samples.push(0.94 * Math.tanh(1.18 * level * v * comp) * fade)
  }
  for (let i = 0; i < pause * 24; i++) samples.push(0)
}
const only = process.argv[4]
if (only && !Object.hasOwn(takes, only)) throw Error('Unknown radio take ' + only)
const words = (s) => s.toLowerCase().replace(/[^a-z]/g, '')
for (const [id, [voice, ...beats]] of Object.entries(takes)) {
  if (only && id !== only) continue
  const line = beats.map((b) => b[3]).join(' ')
  const key =
    Object.keys(cast).find((k) => cast[k] === id) ?? crew.split('"').find((t) => words(t) === words(line))
  if (!key || words(key) !== words(line) || (id.startsWith('fm_') && !crew.includes(key)))
    throw Error(id + ' script mismatch')
  cast[key] = id
  const [mixWeights, ...styles] = profiles[voice]
  identity = mixWeights
  const samples = []
  for (const [i, [speed, pause, level, text]] of beats.entries()) {
    const options = []
    for (const [n, style] of styles.entries()) {
      delivery = style
      const pace = speed * [1, 1.03, 0.975][n]
      const take = await model.generate(text, { voice, speed: pace })
      options.push({ n, style, ...analyse(take.audio) })
    }
    const best = choose(options, id, i)
    const younger = ['june_49', 'june_50', 'june_51'].includes(id)
    const rate = voice === june ? (younger ? 0.992 : 0.959) : 1
    mix(samples, best.signal, level, rate, pause)
    console.log(
      id,
      i,
      best.n,
      best.style,
      Math.round(best.mid),
      best.range.toFixed(1),
      best.end.toFixed(1),
      text,
    )
  }
  const audio = Float32Array.from([...samples, ...new Array(4320).fill(0)])
  await new RawAudio(audio, 24000).save(out + '/' + id + '.wav')
}
fs.writeFileSync(
  out + '/cast.gd',
  original.slice(0, original.indexOf('{')) + JSON.stringify(cast, null, '\t') + '\n',
)
