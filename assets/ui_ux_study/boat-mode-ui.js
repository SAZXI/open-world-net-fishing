const element = id => document.getElementById(id);
let boat = BoatMode.create();
function drawBoat() {
  element('boat-status').textContent = BoatMode.status(boat, element('explicit').checked);
  element('event').textContent = boat.lastEvent;
  element('course').disabled = boat.mode === 'ashore';
  for (const id of ['steer', 'cancel', 'arrive']) element(id).disabled = boat.mode !== 'automatic';
  element('exit').disabled = boat.mode === 'ashore';
  element('board').disabled = boat.mode !== 'ashore';
}
for (const type of ['course', 'steer', 'cancel', 'arrive', 'exit', 'board', 'reset']) {
  element(type).addEventListener('click', () => {
    boat = BoatMode.transition(boat, { type, destination: element('destination').value });
    drawBoat();
    element('boat-status').focus();
  });
}
element('explicit').addEventListener('change', drawBoat);
drawBoat();
