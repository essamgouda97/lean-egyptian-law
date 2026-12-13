import EgLaw.Norm

/-!
# The Constitution of 2014, as amended in 2019: articles about money and work

The rights and duties are `Norm`s. The articles that set aside a share of the country's
income for health, schools, universities and research are numbers, so Lean can add them up.
-/

namespace EgLaw.Constitution

open EgLaw

/-- Article 12: work is a right, a duty and an honour; nobody may be forced to work except
by law, for a public service, for a set time and for fair pay. -/
def workIsARight : Norm :=
  ⟨12, .right, "every citizen", "Work is a right, a duty and an honour that the state guarantees."⟩

/-- Article 13: the state protects workers' rights, and firing them unfairly is forbidden. -/
def noUnfairFiring : Norm :=
  ⟨13, .prohibition, "employers", "Workers may not be fired unfairly."⟩

/-- Article 17: the state provides social insurance. -/
def socialInsurance : Norm :=
  ⟨17, .duty, "the state", "The state guarantees social insurance services."⟩

/-- Article 27: a minimum wage and pension that allow a decent life, and a maximum wage for
everyone paid by state bodies. -/
def minimumAndMaximumWage : Norm :=
  ⟨27, .duty, "the economic system",
    "There must be a minimum wage and pension that allow a decent life, and a maximum wage in state bodies."⟩

/-- Article 38: taxes on people's income rise in bands with what they can pay. -/
def progressiveIncomeTax : Norm :=
  ⟨38, .duty, "the tax system", "Income tax must rise in several bands with what people can pay."⟩

/-- A share of the country's income that an article sets aside for something, at least. -/
structure SpendingFloor where
  article : Nat
  what : String
  percentOfNationalIncome : Nat
  deriving Repr

/-- Articles 18, 19, 21 and 23: the least the government must spend, as a share of the
value of everything the country's people produce in a year (gross national product). -/
def spendingFloors : List SpendingFloor :=
  [ ⟨18, "health", 3⟩,
    ⟨19, "school education", 4⟩,
    ⟨21, "universities", 2⟩,
    ⟨23, "scientific research", 1⟩ ]

/-- Together, the four articles set aside at least this share. -/
def totalSpendingFloor : Nat :=
  (spendingFloors.map (·.percentOfNationalIncome)).sum

end EgLaw.Constitution
