import { calculate } from '/assets/model.mjs';

const form = document.querySelector('#window-form');
const result = document.querySelector('#comparison');
const error = document.querySelector('#input-error');
const format = new Intl.NumberFormat('en', { maximumFractionDigits: 2 });

function readWindow(prefix) {
  const record = {};
  for (const key of ['wins', 'draws', 'losses']) {
    const field = form.elements[prefix + '-' + key];
    if (!field.validity.valid || !Number.isSafeInteger(field.valueAsNumber)) {
      field.focus();
      throw new Error('For ' + (prefix === 'a' ? 'the first' : 'the second') +
        ' window, enter a whole number from 0 to 100 for ' + key + '.');
    }
    record[key] = field.valueAsNumber;
  }
  const games = record.wins + record.draws + record.losses;
  const [points, pace, yieldPct] = calculate('points', record).values;
  return { games, points, pace, yieldPct };
}
function describe(window) {
  if (!window.games) return '0 games, 0 points. The rate is undefined until a match is played.';
  return format.format(window.points) + ' from ' + format.format(3 * window.games) +
    ' available points across ' + window.games + (window.games === 1 ? ' match' : ' matches') +
    '. Points per game: ' + format.format(window.pace) + '. Yield: ' + format.format(window.yieldPct) + '%.';
}
function render() {
  try {
    const a = readWindow('a');
    const b = readWindow('b');
    document.querySelector('#first-output').textContent = describe(a);
    document.querySelector('#second-output').textContent = describe(b);
    const diff = b.yieldPct - a.yieldPct;
    const gap = !a.games || !b.games ? 'Enter a played match in each window to compare their rates.' :
      a.points * b.games === b.points * a.games ? 'Both windows earned the same share of available points.' :
      'The second window’s yield is ' + format.format(Math.abs(diff)) +
      ' percentage points ' + (diff > 0 ? 'higher' : 'lower') + ' than the first.';
    document.querySelector('#gap-output').textContent = gap;
    result.hidden = false;
    error.hidden = true;
  } catch (issue) {
    result.hidden = true;
    error.textContent = issue.message;
    error.hidden = false;
  }
}
form.addEventListener('submit', event => { event.preventDefault(); render(); });
form.addEventListener('reset', () => requestAnimationFrame(render));
form.addEventListener('input', () => { result.hidden = true; error.hidden = true; });
