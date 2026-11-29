(() => {
  const form = document.querySelector('#shots');
  const message = document.querySelector('#message');
  const outputs = ['accuracy','conversion','balance'].map(id => document.getElementById(id));
  function calculate() {
    const fields = ['attempts','target','goals'].map(id => document.getElementById(id));
    const [attempts,target,goals] = fields.map(field => field.valueAsNumber);
    const valid = fields.every(field => Number.isSafeInteger(field.valueAsNumber) && field.valueAsNumber >= 0);
    if (!valid || target > attempts || goals > target) {
      outputs.forEach(output => {output.textContent = '\u2014';});
      message.textContent = !valid ? 'Enter a whole number of zero or more for each count.' : 'Check the counts. On-target attempts cannot exceed all attempts, and goals from shots cannot exceed on-target attempts.';
      return;
    }
    const percent = value => attempts === 0 ? 'N/A' : (100 * value / attempts).toFixed(1) + '%';
    outputs[0].textContent = percent(target);
    outputs[1].textContent = percent(goals);
    outputs[2].textContent = String(target-goals);
    message.textContent = attempts === 0 ? 'With no attempts, accuracy and conversion have no denominator.' : 'Calculated from ' + attempts + ' eligible attempts. The on-target balance does not assign goalkeeper saves.';
  }
  form.addEventListener('submit', event => {event.preventDefault(); calculate();});
  form.addEventListener('input', calculate);
  form.addEventListener('reset', () => requestAnimationFrame(calculate));
  form.hidden = false;
})();
