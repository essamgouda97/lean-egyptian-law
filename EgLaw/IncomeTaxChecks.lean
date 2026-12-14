import EgLaw.IncomeTax

/-!
# Checks on the income tax

Each `theorem` below is a claim about the law as written in `EgLaw.IncomeTax`. Lean only
accepts the file if every claim is proved, so if the encoding changes and a claim stops
being true, the build fails.
-/

namespace EgLaw.IncomeTax

/-- Anyone whose net yearly income is 40,000 pounds or less pays no tax. -/
theorem no_tax_up_to_40000 (income : Nat) (h : income ≤ 40000) : tax income = 0 := by
  have kept : income / 10 * 10 ≤ 600000 := by omega
  unfold tax roundDown bandsLost
  simp only [kept, ite_true, List.drop_zero, scale, taxOnBands, Rate.of]
  omega

/-- Worked examples, checked by running the rules. -/
example : tax 40000 = 0 := by decide
example : tax 55000 = millimes 1500 := by decide
example : tax 600000 = millimes 124750 := by decide

/-- The last nine pounds do not count: income is rounded down to a multiple of ten. -/
theorem tax_rounds_down_to_ten (tens extra : Nat) (h : extra < 10) :
    tax (10 * tens + extra) = tax (10 * tens) := by
  have same : (10 * tens + extra) / 10 * 10 = 10 * tens / 10 * 10 := by omega
  simp only [tax, roundDown, same]

/-- The 600,000-pound cliff: ten more pounds of income past 600,000 cost 4,002.50 pounds
more in tax, because the tax-free band is lost on all of the income. -/
theorem cliff_at_600000 : tax 600010 - tax 600000 = millimes 4002 + 500 := by decide

/-- The tax on `income` pounds once `lost` of the lowest bands are lost. -/
def taxLosing (lost income : Nat) : Nat := taxOnBands income 0 (scale.drop lost)

theorem tax_eq (a : Nat) : tax a = taxLosing (bandsLost (a / 10 * 10)) (a / 10 * 10) := rfl

theorem bandsLost_le_five (a : Nat) : bandsLost a ≤ 5 := by
  unfold bandsLost; repeat' split
  all_goals omega

theorem bandsLost_mono {a b : Nat} (h : a ≤ b) : bandsLost a ≤ bandsLost b := by
  unfold bandsLost; repeat' split
  all_goals omega

theorem rate_of_mono (rate : Rate) {x y : Nat} (h : x ≤ y) : rate.of x ≤ rate.of y :=
  Nat.mul_le_mul_right _ h

/-- On any list of bands, more income never means less tax. -/
theorem taxOnBands_mono {a b : Nat} (h : a ≤ b) (floor : Nat) (bands : List Band) :
    taxOnBands a floor bands ≤ taxOnBands b floor bands := by
  induction bands generalizing floor with
  | nil => simp [taxOnBands]
  | cons band rest ih =>
    obtain ⟨upTo, rate⟩ := band
    cases upTo with
    | none =>
      simp only [taxOnBands]
      exact Nat.add_le_add (rate_of_mono _ (by omega)) (Nat.le_refl _)
    | some limit =>
      simp only [taxOnBands]
      exact Nat.add_le_add (rate_of_mono _ (by omega)) (ih limit)

/-- Losing the lowest band, so the next band's higher rate starts from zero, never lowers the tax. -/
theorem lose_lowest_band (a low high : Nat) (r1 r2 : Rate) (rest : List Band)
    (hl : low ≤ high) (hr : r1.perThousand ≤ r2.perThousand) :
    taxOnBands a 0 (⟨some low, r1⟩ :: ⟨some high, r2⟩ :: rest) ≤
      taxOnBands a 0 (⟨some high, r2⟩ :: rest) := by
  simp only [taxOnBands, Rate.of, Nat.sub_zero]
  have h1 : min a low * r1.perThousand ≤ min a low * r2.perThousand := Nat.mul_le_mul_left _ hr
  have h2 : (min a high - low) * r2.perThousand + min a low * r2.perThousand ≤
      min a high * r2.perThousand := by
    rw [← Nat.add_mul]
    exact Nat.mul_le_mul_right _ (by omega)
  omega

theorem taxLosing_mono_income (lost : Nat) {a b : Nat} (h : a ≤ b) :
    taxLosing lost a ≤ taxLosing lost b :=
  taxOnBands_mono h 0 _

theorem taxLosing_step (lost : Nat) (hl : lost < 5) (a : Nat) :
    taxLosing lost a ≤ taxLosing (lost + 1) a := by
  match lost, hl with
  | 0, _ | 1, _ | 2, _ | 3, _ | 4, _ => exact lose_lowest_band _ _ _ _ _ _ (by decide) (by decide)

theorem taxLosing_mono_lost {k m : Nat} (h : k ≤ m) (hm : m ≤ 5) (a : Nat) :
    taxLosing k a ≤ taxLosing m a := by
  induction m with
  | zero => simp_all
  | succ m ih =>
    rcases Nat.lt_or_eq_of_le h with h | h
    · exact Nat.le_trans (ih (by omega) (by omega)) (taxLosing_step m (by omega) a)
    · subst h; exact Nat.le_refl _

theorem tax_never_falls {a b : Nat} (h : a ≤ b) : tax a ≤ tax b := by
  have hr : a / 10 * 10 ≤ b / 10 * 10 := Nat.mul_le_mul_right 10 (Nat.div_le_div_right h)
  rw [tax_eq, tax_eq]
  exact Nat.le_trans (taxLosing_mono_income _ hr)
    (taxLosing_mono_lost (bandsLost_mono hr) (bandsLost_le_five _) _)

/-- Article 13: after the 20,000-pound personal exemption, anyone whose yearly income is
60,000 pounds or less pays no tax. -/
theorem exemption_frees_first_60000 (income : Nat) (h : income ≤ 60000) :
    tax (income - personalExemption) = 0 :=
  no_tax_up_to_40000 _ (by unfold personalExemption; omega)

end EgLaw.IncomeTax
