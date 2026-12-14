import EgLaw.Money

/-!
# Social Insurance and Pensions Law 148 of 2019: what is paid in

Article 19 sets the contributions to old-age, disability and death insurance, the part of
social insurance that pays pensions. The law took effect on 1 January 2020.
-/

namespace EgLaw.SocialInsurance

open EgLaw

/-- Article 19 (1a): for the first group in Article 2, the employer pays 12% of the wages of
its insured workers each month. -/
def employerRate : Rate := ⟨120⟩

/-- Article 19 (1b): for the first group in Article 2, the insured worker pays 9% of their own
wage each month. -/
def workerRate : Rate := ⟨90⟩

/-- Article 19 (1a): the employer's monthly share, in millimes, on a monthly wage in pounds. -/
def employerShare (wage : Nat) : Nat := employerRate.of wage

/-- Article 19 (1b): the worker's monthly share, in millimes, on a monthly wage in pounds. -/
def workerShare (wage : Nat) : Nat := workerRate.of wage

/-- Article 19 (2): for the second and third groups in Article 2, 21% of the monthly
contribution income the insured person chooses from the table in the executive regulations. -/
def chosenIncomeRate : Rate := ⟨210⟩

/-- Article 19 (2): the monthly contribution, in millimes, on a chosen monthly income in pounds. -/
def chosenIncomeContribution (chosenIncome : Nat) : Nat := chosenIncomeRate.of chosenIncome

/-- Article 19 (3a): for the fourth group in Article 2, the insured person pays 9% of the
minimum contribution wage each month. -/
def fourthGroupRate : Rate := ⟨90⟩

/-- Article 19 (3b): for the fourth group in Article 2, the public treasury pays 12% of the
minimum contribution wage each month. -/
def treasuryRate : Rate := ⟨120⟩

/-- Article 19 (3a): the fourth group's own monthly share, in millimes, given the minimum
contribution wage in pounds. -/
def fourthGroupShare (minimumWage : Nat) : Nat := fourthGroupRate.of minimumWage

/-- Article 19 (3b): the treasury's monthly share for the fourth group, in millimes, given the
minimum contribution wage in pounds. -/
def treasuryShare (minimumWage : Nat) : Nat := treasuryRate.of minimumWage

/-- Article 19: the rate of contributions rises every seven years from the date the law took
effect. -/
def yearsPerRise : Nat := 7

/-- Article 19: each rise adds 1% (10 parts per thousand). -/
def risePerStep : Nat := 10

/-- Article 19: the total rate of contributions may not go above 26%. -/
def maxTotal : Nat := 260

/-- The employer's and worker's rates together at the start: 12% + 9% = 21%. -/
def startTotal : Nat := employerRate.perThousand + workerRate.perThousand

/-- Article 19: the total rate, in parts per thousand, after `fullYears` complete years since
the law took effect: 1% more for every seven years, never above 26%. -/
def totalRate (fullYears : Nat) : Nat :=
  min maxTotal (startTotal + risePerStep * (fullYears / yearsPerRise))

/-- Article 19: the rises are split equally between employer and worker, so each side's rate
goes up by half of the rise so far. -/
def employerRateAfter (fullYears : Nat) : Nat :=
  employerRate.perThousand + (totalRate fullYears - startTotal) / 2

/-- Article 19: the worker's rate after `fullYears` complete years, with half of the rise. -/
def workerRateAfter (fullYears : Nat) : Nat :=
  workerRate.perThousand + (totalRate fullYears - startTotal) / 2

end EgLaw.SocialInsurance
