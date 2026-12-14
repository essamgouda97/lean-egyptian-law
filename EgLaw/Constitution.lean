import EgLaw.Norm
import EgLaw.Money

/-!
# The Constitution of 2014, as amended in 2019: articles about money and work

The rights and duties are `Norm`s. The articles that set aside a share of the country's
income for health, schools, universities and research are numbers, so Lean can add them up.
-/

namespace EgLaw.Constitution

open EgLaw

/-- Article 12: work is a right, a duty and an honour that the state guarantees. -/
def workIsARight : Norm :=
  ⟨12, .right, "the state guarantees it", "Work is a right, a duty and an honour that the state guarantees."⟩

/-- Article 12: no citizen may be forced to work, except by law, for a public service, for a
set time, for fair pay, and without harming their basic rights. -/
def noForcedWork : Norm :=
  ⟨12, .prohibition, "every citizen",
    "No citizen may be forced to work, except by law, for a public service, for a set time, for fair pay, and without harming their basic rights."⟩

/-- Article 13: the state must protect workers' rights, build balanced work relations, guarantee
collective bargaining, and protect workers from risks at work with security, safety and
occupational health, as the law sets out. -/
def workersRights : Norm :=
  ⟨13, .duty, "the state",
    "The state must keep workers' rights, work for balanced relations between the two sides of production, guarantee ways of collective bargaining, and protect workers from risks at work by making sure security, safety and occupational health conditions are met, all as the law sets out."⟩

/-- Article 13: firing workers unfairly is forbidden, as the law sets out. -/
def noUnfairFiring : Norm :=
  ⟨13, .prohibition, "workers (protected)", "Workers may not be fired unfairly, all as the law sets out."⟩

/-- Article 17: the state provides social insurance. -/
def socialInsurance : Norm :=
  ⟨17, .duty, "the state", "The state guarantees social insurance services."⟩

/-- Article 27: a minimum wage and pension that allow a decent life, and a maximum wage for
everyone who works for pay in state bodies, as the law sets out. -/
def minimumAndMaximumWage : Norm :=
  ⟨27, .duty, "the economic system",
    "There must be a minimum for wages and pensions that allows a decent life, and a maximum in state bodies for everyone who works for pay, as the law sets out."⟩

/-- Article 38: taxes on people's income rise in bands with what they can pay. -/
def progressiveIncomeTax : Norm :=
  ⟨38, .duty, "the tax system", "Income tax must rise in several bands with what people can pay."⟩

/-- The least share of the country's income that government spending on something must reach.
Each article also says the share must rise gradually until it matches world rates:
`risesGraduallyToWorldRates` records that duty. -/
structure SpendingFloor where
  article : Nat
  what : String
  atLeast : Rate
  risesGraduallyToWorldRates : Bool
  deriving Repr

/-- Articles 18, 19, 21 and 23: the least the government must spend, as a share of the value
of everything the country's people produce in a year (gross national product). Rates are
parts per thousand, so 3% is `⟨30⟩`. -/
def spendingFloors : List SpendingFloor :=
  [ ⟨18, "health", ⟨30⟩, true⟩,
    ⟨19, "education", ⟨40⟩, true⟩,
    ⟨21, "university education", ⟨20⟩, true⟩,
    ⟨23, "scientific research", ⟨10⟩, true⟩ ]

/-- The floor an article sets, if it sets one. -/
def floorOf (article : Nat) : Option SpendingFloor :=
  spendingFloors.find? (·.article == article)

/-- Together, the four articles set aside at least this share, in parts per thousand. -/
def totalSpendingFloor : Nat :=
  (spendingFloors.map (·.atLeast.perThousand)).sum

end EgLaw.Constitution
