// Draws the report from DATA, which sql/10_report_data.sql writes to data.js.

// ---- small helpers ----

const $ = (id) => document.getElementById(id);
const signed = (value) => (value > 0 ? '+' : '') + value;
const shortName = (department) => department.replace('Department of ', '');

function element(tag, className, ...children) {
  const node = document.createElement(tag);
  if (className) node.className = className;
  node.append(...children);
  return node;
}

function bar(widthPct, color) {
  const node = element('i');
  node.style.width = widthPct + '%';
  if (color) node.style.background = color;
  return node;
}

// Anything with a data-tip attribute inside root shows it on hover.
function addTips(root) {
  const tip = $('tip');
  root.onpointermove = (event) => {
    const target = event.target.closest('[data-tip]');
    tip.style.opacity = target ? 1 : 0;
    if (!target) return;
    tip.textContent = target.dataset.tip;
    tip.style.left = Math.max(8, Math.min(event.clientX + 14, innerWidth - tip.offsetWidth - 8)) + 'px';
    tip.style.top = Math.max(8, event.clientY - tip.offsetHeight - 12) + 'px';
  };
  root.onpointerleave = () => (tip.style.opacity = 0);
}

// ---- staff by years of service ----

function drawYears() {
  const svg = $('years');
  const width = svg.clientWidth;
  const height = svg.clientHeight;
  const small = width < 600;
  const slot = width / DATA.years.length;
  const baseline = height - 30;
  const top = Math.max(...DATA.years) * 1.06;
  const y = (people) => baseline - (people / top) * baseline;

  const label = (year) => (year === 40 ? '40 or more years' : year === 1 ? '1 year' : year + ' years');
  let drawing = DATA.years
    .map((people, year) => `
      <g data-tip="${people} people\n${label(year)}">
        <rect x="${year * slot}" y="0" width="${slot}" height="${height}" fill="transparent"/>
        <rect x="${year * slot + 1}" y="${y(people)}" width="${slot - 2}" height="${baseline - y(people)}"
          fill="${year >= 20 ? '#c4122f' : '#15120c'}"/>
      </g>`)
    .join('');

  const axis = [
    { x: 4, anchor: 'start', text: small ? 'New' : 'Under a year' },
    { x: 10.5 * slot, anchor: 'middle', text: '10 years' },
    { x: 20.5 * slot, anchor: 'middle', text: '20 years' },
    { x: 30.5 * slot, anchor: 'middle', text: '30 years' },
    { x: width - 4, anchor: 'end', text: '40+' },
  ];
  for (const { x, anchor, text } of axis) {
    drawing += `<text x="${x}" y="${height - 9}" font-size="14" font-weight="600" text-anchor="${anchor}">${text}</text>`;
  }

  if (small) {
    drawing += `<text x="${5 * slot + 2}" y="${y(190)}" font-size="14" font-weight="700">467</text>`;
  } else {
    const x = 5 * slot + 4;
    drawing += `
      <text x="${x}" y="${y(330)}" font-size="15" font-weight="700">Only 467</text>
      <text x="${x}" y="${y(330) + 18}" font-size="15">hired in</text>
      <text x="${x}" y="${y(330) + 36}" font-size="15">2009-11</text>`;
  }
  drawing += `
    <text x="${20.3 * slot}" y="${y(310)}" font-size="${small ? 15 : 22}" font-weight="800"
      fill="#c4122f">1,991 people</text>
    <text x="${20.3 * slot}" y="${y(310) + (small ? 18 : 24)}" font-size="${small ? 14 : 16}"
      fill="#15120c">with 20 or more years</text>`;
  svg.innerHTML = drawing;
}

// ---- departments by years of service ----

const BANDS = ['0-1', '2-4', '5-9', '10-14', '15-19', '20-24', '25+'];

function drawGrid() {
  const header = element('tr', '', ...['', ...BANDS].map((text) => element('th', '', text)));

  const rows = DATA.departments.map(([department, counts, total]) => {
    const cells = counts.map((people, band) => {
      const share = (people / total) * 100;
      const strength = Math.min(100, Math.round((share / 32) * 100)); // 32% or more gets the full color
      const longServing = band > 4;
      const cell = element('td', '', Math.round(share));
      cell.style.background = `color-mix(in srgb, var(${longServing ? '--red' : '--bar'}) ${strength}%, var(--bg))`;
      cell.style.color = strength <= 52 ? 'var(--ink)' : longServing ? 'var(--onred)' : 'var(--bg)';
      cell.dataset.tip =
        `${people} of ${total} people (${share.toFixed(1)}%)\n${shortName(department)}, ${BANDS[band]} years`;
      return cell;
    });
    return element('tr', '', element('th', '', shortName(department)), ...cells);
  });

  $('grid').append(element('thead', '', header), element('tbody', '', ...rows));
}

// ---- slider: what if everyone past a number of years left? ----

function drawPlanner() {
  const cutoff = +$('cut').value;
  const departments = {};
  let allStaff = 0;
  let leavers = 0;
  let salaries = 0;

  for (const [name, years, people, pay] of DATA.planner) {
    departments[name] ??= { name, staff: 0, leavers: 0 };
    departments[name].staff += people;
    allStaff += people;
    if (years < cutoff) continue;
    departments[name].leavers += people;
    leavers += people;
    salaries += pay;
  }

  $('cutn').textContent = cutoff;
  $('ppl').textContent = leavers.toLocaleString();
  $('pplt').textContent = `people, ${((leavers / allStaff) * 100).toFixed(0)}% of staff`;
  $('pay').textContent = `$${(salaries / 1e6).toFixed(0)}M`;

  const share = (department) => (department.leavers / department.staff) * 100;
  const hardestHit = Object.values(departments)
    .filter((department) => department.staff >= 100)
    .sort((a, b) => share(b) - share(a))
    .slice(0, 6);
  $('lose').replaceChildren(
    ...hardestHit.map((department) =>
      element('div', '',
        element('div', '', shortName(department.name)),
        element('span', '', bar(share(department)), `${share(department).toFixed(0)}%, ${department.leavers} people`))),
  );
}

// ---- job titles: long-serving staff against the people behind them ----

function drawTitles() {
  const most = Math.max(...DATA.titles.flatMap(([, veterans, nextInLine]) => [veterans, nextInLine]));
  const line = (people, color) => element('div', '', bar((people / most) * 86, color), people);
  $('pairs').append(
    ...DATA.titles.map(([title, veterans, nextInLine]) =>
      element('div', 'pair',
        element('span', '', title), line(veterans, 'var(--red)'), line(nextInLine, 'var(--bar)'))),
  );
}

// ---- pay gap with its range ----

function drawSteps() {
  // The scale runs from -3% to +5%.
  const position = (pct) => ((pct + 3) / 8) * 100 + '%';

  const steps = DATA.steps.map(([name, gap, low, high, women]) => {
    const zero = element('s');
    const range = bar(((high - low) / 8) * 100);
    const dot = element('b');
    zero.style.left = position(0);
    range.style.left = position(low);
    dot.style.left = position(gap);
    return element('div', 'step',
      element('p', '', element('span', '', name), element('span', 'n', signed(gap) + '%')),
      element('div', 'track', element('u'), zero, range, dot),
      element('small', '', `Range ${signed(low)}% to ${signed(high)}%, ${women.toLocaleString()} women compared`));
  });
  $('steps').append(...steps);
}

// ---- pay gap against experience gap, one dot per job title ----

const titleGaps = DATA.gaps.map(([title, years, pay, women, men]) => ({ title, years, pay, women, men }));

// Straight line of best fit (least squares).
function fitLine(points) {
  const mean = (key) => points.reduce((total, p) => total + p[key], 0) / points.length;
  const meanYears = mean('years');
  const meanPay = mean('pay');
  let together = 0;
  let spread = 0;
  for (const p of points) {
    together += (p.years - meanYears) * (p.pay - meanPay);
    spread += (p.years - meanYears) ** 2;
  }
  return (years) => meanPay + (together / spread) * (years - meanYears);
}

function drawGaps() {
  const svg = $('gap');
  const width = svg.clientWidth;
  const height = svg.clientHeight;
  const left = 46, right = width - 12, top = 26, bottom = height - 46;
  const x = (years) => left + ((years + 10) / 18) * (right - left); // -10 to 8 years
  const y = (pay) => top + ((15 - pay) / 30) * (bottom - top); // 15% to -15%
  let drawing = '';

  for (const pay of [-10, -5, 0, 5, 10]) {
    drawing += `
      <line x1="${left}" x2="${right}" y1="${y(pay)}" y2="${y(pay)}" stroke="var(${pay ? '--line' : '--mute'})"/>
      <text x="${left - 7}" y="${y(pay) + 5}" text-anchor="end" font-size="13" fill="var(--mute)">${signed(pay)}%</text>`;
  }
  for (const years of [-8, -4, 0, 4, 8]) {
    drawing += `<text x="${x(years)}" y="${bottom + 20}" text-anchor="${years === 8 ? 'end' : 'middle'}" font-size="13"
      fill="var(--mute)">${signed(years)}</text>`;
  }
  drawing += `<line x1="${x(0)}" x2="${x(0)}" y1="${top}" y2="${bottom}" stroke="var(--mute)"/>`;

  const fitted = fitLine(titleGaps);
  drawing += `<line x1="${x(-9.5)}" y1="${y(fitted(-9.5))}" x2="${x(7.5)}" y2="${y(fitted(7.5))}"
    stroke="var(--ink)" stroke-width="1.5" stroke-dasharray="6 4"/>`;

  // Large dots first, so small ones stay visible on top.
  const people = (t) => t.women + t.men;
  for (const t of [...titleGaps].sort((a, b) => people(b) - people(a))) {
    const tip = [
      t.title,
      `Women paid ${signed(t.pay)}% against men`,
      `Women have ${Math.abs(t.years)} ${t.years < 0 ? 'fewer' : 'more'} years`,
      `${t.women} women, ${t.men} men`,
    ].join('\n');
    drawing += `<circle cx="${x(t.years)}" cy="${y(t.pay)}" r="${4 + Math.sqrt(people(t)) * 0.55}" fill="var(--red)"
      fill-opacity=".72" stroke="var(--bg)" stroke-width="2" data-tip="${tip}"/>`;
  }

  const labels = [
    { title: 'Firefighter/Rescuer III', text: 'Firefighter III', dx: -18, anchor: 'end' },
    { title: 'Correctional Specialist III', text: 'Correctional Specialist III', dx: 12, anchor: 'start' },
    { title: 'Manager II', text: 'Manager II', dx: 14, anchor: 'start' },
  ];
  for (const { title, text, dx, anchor } of labels) {
    const t = titleGaps.find((row) => row.title === title);
    drawing += `<text x="${x(t.years) + dx}" y="${y(t.pay) + 5}" text-anchor="${anchor}" font-size="13" font-weight="600"
      fill="var(--ink)" stroke="var(--bg)" stroke-width="4" paint-order="stroke">${text}</text>`;
  }

  drawing += `
    <text x="0" y="13" font-size="13" fill="var(--mute)">Women's pay against men's</text>
    <text x="${right}" y="${height - 6}" text-anchor="end" font-size="13"
      fill="var(--mute)">Women's average years of service minus men's</text>`;
  svg.innerHTML = drawing;
}

// ---- start ----

drawGrid();
drawTitles();
drawSteps();
drawPlanner();
$('cut').oninput = drawPlanner;
['years', 'grid', 'gap'].forEach((id) => addTips($(id)));

// These two depend on the width of the page, so they're drawn again when it changes.
function drawCharts() {
  drawYears();
  drawGaps();
}
drawCharts();
new ResizeObserver(drawCharts).observe(document.body);
