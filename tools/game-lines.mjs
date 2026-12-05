// tools/game-lines.mjs: an example game's own lines, and the ratchet that holds them to its record (the first slice's
// step 10; KYR-14: "CI fails when its line count grows", raising it "a decision, made with its reason"). node 22 or
// later; no npm packages.
//
//   node tools/game-lines.mjs count <game>                      # "<n>", then a line a file: what the game wrote
//   node tools/game-lines.mjs check <record.json> <game>        # held to the record's last entry
//   node tools/game-lines.mjs record <record.json> <game> <why> # appended as its last entry
//
// What is counted is every non-blank line, a comment's too, of the files the game writes: its kama under src/ and its
// records under src/ and content/. What the tool generates is not counted (src/generated/, *.generated.kama: kyoten
// writes them and never commits them), nor the manifest, which `kyoten new` writes (KYR-30), nor any other file under
// content/, which is an asset with a budget of its own. A line is a line feed's run of text; a last line with no line
// feed counts.
//
// `check` fails when the game is above its record, saying by how much and in which files: raising a record takes a
// written reason, as every budget does, and never refuses a feature. A game below its record passes and says to lower
// it, so the record keeps identifying growth. `record` appends an entry, its date, the count, each file's and the
// reason; tools/update-lines.sh calls it.
import fs from 'node:fs';
import path from 'node:path';

const RECORD_HOW = 'tools/update-lines.sh <game> "<why>"';

function nonBlank(file) {
    return fs.readFileSync(file, 'utf8').split('\n').filter(line => line.trim() !== '').length;
}

// The files a game wrote under `dir`, relative to `game`, sorted, each with its count.
function walk(game, dir, wanted, into) {
    const at = path.join(game, dir);
    if (!fs.existsSync(at)) return;
    for (const entry of fs.readdirSync(at, { withFileTypes: true })) {
        const rel = path.posix.join(dir, entry.name);
        if (entry.isDirectory()) {
            if (rel === 'src/generated') continue;
            walk(game, rel, wanted, into);
        } else if (entry.isFile() && wanted(entry.name)) {
            into.push(rel);
        }
    }
}

function counted(game) {
    if (!fs.existsSync(path.join(game, 'kama.json'))) return { why: `FAIL ${game} holds no kama.json: not a game` };
    const files = [];
    const records = name => name.endsWith('.records.json');
    walk(game, 'src', name => records(name) || (name.endsWith('.kama') && !name.endsWith('.generated.kama')), files);
    walk(game, 'content', records, files);
    files.sort();
    const each = {};
    let lines = 0;
    for (const f of files) {
        each[f] = nonBlank(path.join(game, f));
        lines += each[f];
    }
    if (lines === 0) return { why: `FAIL ${game} wrote no lines: no kama under src/ and no records` };
    return { lines, each };
}

const listed = each => Object.entries(each).map(([f, n]) => `${f} ${n}`).join(', ');

// The record at `file` and its last entry, or why they cannot be used. With `starting`, `record` may begin one.
function readRecord(file, starting) {
    if (!fs.existsSync(file)) {
        return starting ? { record: null, last: null } : { why: `FAIL no record at ${file}: write one with ${RECORD_HOW}` };
    }
    let record;
    try { record = JSON.parse(fs.readFileSync(file, 'utf8')); } catch { return { why: `FAIL the record at ${file} is not JSON` }; }
    if (!record || !Array.isArray(record.history)) return { why: `FAIL the record at ${file} has no history` };
    if (record.history.length === 0) {
        return starting ? { record, last: null } : { why: `FAIL the record at ${file} has no entry: write one with ${RECORD_HOW}` };
    }
    const last = record.history[record.history.length - 1];
    const of = `the record's last entry, of ${last && last.date},`;
    if (!last || !Number.isInteger(last.lines) || last.lines <= 0) return { why: `FAIL ${of} does not give its lines as a count` };
    if (typeof last.why !== 'string' || last.why.trim() === '') return { why: `FAIL ${of} gives no reason` };
    return { record, last };
}

function check(file, game) {
    const c = counted(game);
    if (c.why) return [c.why, 1];
    const r = readRecord(file, false);
    if (r.why) return [r.why, 1];
    const limit = r.last.lines;
    const said = `${c.lines} lines (${listed(c.each)})`;
    if (c.lines > limit) return [`FAIL ${said}, ${c.lines - limit} over its record's ${limit}: raising the record takes a written reason (${RECORD_HOW})`, 1];
    if (c.lines < limit) return [`ok   ${said}, ${limit - c.lines} under its record's ${limit}: lower the record (${RECORD_HOW})`, 0];
    return [`ok   ${said}, as its record says`, 0];
}

function record(file, game, why) {
    if (typeof why !== 'string' || why.trim() === '') return ['FAIL a record takes a written reason', 1];
    const c = counted(game);
    if (c.why) return [c.why, 1];
    // A record that cannot be read is never overwritten: a person looks at it first.
    const r = readRecord(file, true);
    if (r.why) return [r.why, 1];
    const rec = r.record || {
        measures: "the game's own lines: every non-blank line, a comment's too, of its kama under src/ and its records " +
            'under src/ and content/, never what the tool generates, the manifest or an asset (tools/game-lines.mjs in ' +
            'kyoten). Each entry is a count the game had, and why.',
        history: [],
    };
    if (r.last && r.last.lines === c.lines && listed(r.last.files || {}) === listed(c.each)) {
        return [`FAIL the record already says ${c.lines} lines (${listed(c.each)})`, 1];
    }
    const now = new Date();
    const date = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(now.getDate()).padStart(2, '0')}`;
    rec.history.push({ date, lines: c.lines, files: c.each, why: why.trim() });
    fs.writeFileSync(file, JSON.stringify(rec, null, 2) + '\n');
    const before = r.last ? `, where it said ${r.last.lines}` : '';
    return [`recorded ${c.lines} lines (${listed(c.each)}) in ${file}${before}`, 0];
}

const [cmd, ...args] = process.argv.slice(2);
let out;
if (cmd === 'count' && args.length === 1) {
    const c = counted(args[0]);
    out = c.why ? [c.why, 1] : [`${c.lines}\n${Object.entries(c.each).map(([f, n]) => `${f} ${n}`).join('\n')}`, 0];
} else if (cmd === 'check' && args.length === 2) {
    out = check(...args);
} else if (cmd === 'record' && args.length === 3) {
    out = record(...args);
} else {
    out = ['usage: node tools/game-lines.mjs count <game> | check <record> <game> | record <record> <game> <why>', 2];
}
console.log(out[0]);
process.exit(out[1]);
