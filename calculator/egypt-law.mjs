// A month's pay under Egyptian law, for the browser.
//
// A line-by-line copy of EgLaw/Payslip.lean and the rules it uses (IncomeTax, SocialInsurance,
// Labour). Lean proves things about those definitions; this copy is not proved, so
// tools/test-calculator.mjs checks that it gives exactly the answers Lean gives on hundreds of
// cases (export/calculator-cases.json, made by tools/check.py --export). Money is whole pounds
// in, whole millimes out (1,000 to a pound); rates are parts per thousand. Plain integers
// throughout, as in Lean: no rounding happens except where the Lean code rounds down.

/** Subtraction on whole numbers stops at zero, as in Lean. */
const sub = (a, b) => Math.max(0, a - b);
const div = (a, b) => Math.floor(a / b);

// ---------- Income Tax Law, Articles 8 and 13 (EgLaw/IncomeTax.lean) ----------

/** Article 8: [upper limit in pounds, or null for no limit; rate in parts per thousand]. */
export const SCALE = [[40000, 0], [55000, 100], [70000, 150], [200000, 200], [400000, 225], [1200000, 250], [null, 275]];

/** Article 8: how many of the lowest bands a person loses, by net yearly income. */
export function bandsLost(income) {
  if (income <= 600000) return 0;
  if (income <= 700000) return 1;
  if (income <= 800000) return 2;
  if (income <= 900000) return 3;
  if (income <= 1200000) return 4;
  return 5;
}

function taxOnBands(income, floor, bands) {
  let total = 0;
  for (const [limit, rate] of bands) {
    const top = limit === null ? income : Math.min(income, limit);
    total += rate * sub(top, floor);
    if (limit === null) break;
    floor = limit;
  }
  return total;
}

/** Article 8: tax in millimes on a net yearly income in pounds, first rounded down to ten pounds. */
export function tax(income) {
  const rounded = div(income, 10) * 10;
  return taxOnBands(rounded, 0, SCALE.slice(bandsLost(rounded)));
}

/** Article 13: the yearly personal exemption for an employee, in pounds. */
export const PERSONAL_EXEMPTION = 20000;

/** Yearly tax in millimes on a year's salary in pounds after social insurance. */
export const salaryTax = pay => tax(sub(pay, PERSONAL_EXEMPTION));

// ---------- Social Insurance Law 148 of 2019, Article 19 (EgLaw/SocialInsurance.lean) ----------

export const EMPLOYER_RATE = 120, WORKER_RATE = 90;
const START_TOTAL = EMPLOYER_RATE + WORKER_RATE, YEARS_PER_RISE = 7, RISE_PER_STEP = 10, MAX_TOTAL = 260;

/** Article 19: the total rate after `fullYears` complete years since the law took effect. */
export const totalRate = fullYears => Math.min(MAX_TOTAL, START_TOTAL + RISE_PER_STEP * div(fullYears, YEARS_PER_RISE));
export const employerRateAfter = fullYears => EMPLOYER_RATE + div(sub(totalRate(fullYears), START_TOTAL), 2);
export const workerRateAfter = fullYears => WORKER_RATE + div(sub(totalRate(fullYears), START_TOTAL), 2);

// ---------- Labour Law 14 of 2025, Articles 12, 117, 124, 156 (EgLaw/Labour.lean) ----------

export const RAISE_RATE = 30, MAX_HOURS_PER_DAY = 8, MAX_HOURS_PER_WEEK = 48, NOTICE_MONTHS = 3;

/** Article 124 for a worker with no disability and no listed risky work. */
export function leaveDays(fullYears, age) {
  if (fullYears >= 10 || age > 50) return 30;
  if (fullYears >= 1) return 21;
  return 15;
}

// ---------- The payslip (EgLaw/Payslip.lean) ----------

export const SOCIAL_INSURANCE_START = 2020;

/** [year, highest monthly wage contributions are charged on], from the National Organization
 *  for Social Insurance. A year after the last one listed uses the last one listed. */
export const CONTRIBUTION_WAGE_CAPS = [[2026, 16700]];

export function contributionWageCap(year) {
  const known = CONTRIBUTION_WAGE_CAPS.filter(([y]) => y <= year);
  return known.length ? known[known.length - 1][1] : CONTRIBUTION_WAGE_CAPS[0][1];
}

export const insuredWage = (year, wage) => Math.min(wage, contributionWageCap(year));
export const yearsInForce = year => sub(year, SOCIAL_INSURANCE_START);
export const workerContribution = (year, wage) => insuredWage(year, wage) * workerRateAfter(yearsInForce(year));
export const employerContribution = (year, wage) => insuredWage(year, wage) * employerRateAfter(yearsInForce(year));
export const yearlyPayAfterContributions = (year, wage) => div(12 * sub(wage * 1000, workerContribution(year, wage)), 1000);
export const monthlyTax = (year, wage) => div(salaryTax(yearlyPayAfterContributions(year, wage)), 12);
export const takeHome = (year, wage) => sub(sub(wage * 1000, workerContribution(year, wage)), monthlyTax(year, wage));
export const minimumRaise = (year, wage) => insuredWage(year, wage) * RAISE_RATE;

/** Everything the page shows, for a monthly wage in whole pounds. */
export function payslip({ year, wage, fullYears, age }) {
  return {
    wage: wage * 1000,
    insuredWage: insuredWage(year, wage),
    capped: wage > contributionWageCap(year),
    cap: contributionWageCap(year),
    workerRate: workerRateAfter(yearsInForce(year)),
    employerRate: employerRateAfter(yearsInForce(year)),
    workerContribution: workerContribution(year, wage),
    employerContribution: employerContribution(year, wage),
    monthlyTax: monthlyTax(year, wage),
    takeHome: takeHome(year, wage),
    minimumRaise: minimumRaise(year, wage),
    leaveDays: leaveDays(fullYears, age),
    noticeMonths: NOTICE_MONTHS,
    maxHoursPerDay: MAX_HOURS_PER_DAY,
    maxHoursPerWeek: MAX_HOURS_PER_WEEK,
  };
}
