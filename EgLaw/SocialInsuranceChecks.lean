import EgLaw.SocialInsurance

/-!
# Checks on the Social Insurance Law
-/

namespace EgLaw.SocialInsurance

/-- Employer and worker together pay 21% of the wage, for every wage. -/
theorem employee_total_21_percent (wage : Nat) :
    (employerShare wage + workerShare wage) * 100 = millimes wage * 21 := by
  simp only [employerShare, workerShare, employerRate, workerRate, Rate.of, millimes]; omega

/-- The second and third groups pay 21% of the income they choose, for every income. -/
theorem chosen_income_21_percent (income : Nat) :
    chosenIncomeContribution income * 100 = millimes income * 21 := by
  simp only [chosenIncomeContribution, chosenIncomeRate, Rate.of, millimes]; omega

/-- For the fourth group, the person and the treasury together pay 21% of the minimum
contribution wage, and for any minimum wage above zero the treasury pays more. -/
theorem fourth_group_total_21_percent (minimumWage : Nat) (h : minimumWage > 0) :
    (fourthGroupShare minimumWage + treasuryShare minimumWage) * 100 = millimes minimumWage * 21 ∧
    fourthGroupShare minimumWage < treasuryShare minimumWage := by
  simp only [fourthGroupShare, treasuryShare, fourthGroupRate, treasuryRate, Rate.of, millimes]
  omega

/-- The total rate starts at 21% and stays there for the first seven years. -/
theorem first_seven_years_21_percent (fullYears : Nat) (h : fullYears < 7) :
    totalRate fullYears = 210 := by
  simp only [totalRate, maxTotal, startTotal, employerRate, workerRate, risePerStep, yearsPerRise]
  omega

/-- After seven full years the total rate is 22%. -/
theorem after_seven_years_22_percent : totalRate 7 = 220 := by decide

/-- The total rate never goes above 26%, however many years pass. -/
theorem never_above_26_percent (fullYears : Nat) : totalRate fullYears ≤ 260 := by
  simp only [totalRate, maxTotal]; omega

/-- From 35 full years on, the total rate is 26% and rises no more. -/
theorem capped_from_35_years (fullYears : Nat) (h : fullYears ≥ 35) :
    totalRate fullYears = 260 := by
  simp only [totalRate, maxTotal, startTotal, employerRate, workerRate, risePerStep, yearsPerRise]
  omega

/-- Split equally: the employer's and the worker's rates always add up to the total rate. -/
theorem shares_add_up (fullYears : Nat) :
    employerRateAfter fullYears + workerRateAfter fullYears = totalRate fullYears := by
  simp only [employerRateAfter, workerRateAfter, totalRate, maxTotal, startTotal, employerRate,
    workerRate, risePerStep, yearsPerRise]
  omega

end EgLaw.SocialInsurance
