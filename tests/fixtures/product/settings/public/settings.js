const clinic = document.getElementById('clinic');
const reminders = document.getElementById('reminders');
const status = document.getElementById('status');

const settings = await (await fetch('/api/settings')).json();
clinic.name.value = settings.name;
clinic.phone.value = settings.phone;
clinic.email.value = settings.email;
settings.reminders.forEach((hours, i) => (reminders['r' + i].value = hours));
reminders.channel.value = settings.channel;

async function save(changes) {
  const res = await fetch('/api/settings', {
    method: 'PUT',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ ...settings, ...changes }),
  });
  const body = await res.json();
  status.textContent = res.ok ? 'Saved.' : body.error;
}

clinic.addEventListener('submit', (e) => {
  e.preventDefault();
  save({ name: clinic.name.value, phone: clinic.phone.value, email: clinic.email.value });
});

reminders.addEventListener('submit', (e) => {
  e.preventDefault();
  save({
    reminders: [0, 1, 2, 3, 4].map((i) => Number(reminders['r' + i].value)),
    channel: reminders.channel.value,
  });
});
