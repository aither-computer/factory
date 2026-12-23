namespace Factory.Cost

/-- A lower-is-better measurement, in the same units as the frozen baseline.
`allowance` is a percentage, not a floating point fraction. -/
inductive Decision where
  | invalid | within | regression | uncertain
  deriving DecidableEq

def classify (baseline allowance lo hi : Nat) : Decision :=
  if baseline = 0 ∨ hi < lo then .invalid
  else if 100 * hi ≤ (100 + allowance) * baseline then .within
  else if (100 + allowance) * baseline < 100 * lo then .regression
  else .uncertain

/-- An accepted interval contains no value above the allowed cost. -/
theorem within_bound {b a l h x : Nat}
    (result : classify b a l h = .within) (upper : x ≤ h) :
    100 * x ≤ (100 + a) * b := by
  unfold classify at result
  split at result
  · contradiction
  split at result
  · exact Nat.le_trans (Nat.mul_le_mul_left 100 upper) (by assumption)
  split at result <;> contradiction

/-- A confirmed regression cannot be explained by a within-budget value. -/
theorem regression_bound {b a l h x : Nat}
    (result : classify b a l h = .regression) (lower : l ≤ x) :
    (100 + a) * b < 100 * x := by
  unfold classify at result
  split at result
  · contradiction
  split at result
  · contradiction
  split at result
  · exact Nat.lt_of_lt_of_le (by assumption) (Nat.mul_le_mul_left 100 lower)
  · contradiction

/-- The interval straddles the inclusive limit exactly when it remains open. -/
theorem uncertain_iff (b a l h : Nat) :
    classify b a l h = .uncertain ↔
      b ≠ 0 ∧ l ≤ h ∧ 100 * l ≤ (100 + a) * b ∧ (100 + a) * b < 100 * h := by
  unfold classify
  constructor
  · intro result
    split at result
    · contradiction
    rename_i valid
    split at result
    · contradiction
    rename_i over
    split at result
    · contradiction
    rename_i under
    exact ⟨fun zero => valid (.inl zero),
           Nat.le_of_not_lt (fun inverted => valid (.inr inverted)),
           Nat.le_of_not_lt under, Nat.lt_of_not_ge over⟩
  · rintro ⟨positive, ordered, lower, upper⟩
    rw [ite_eq_right (show ¬(b = 0 ∨ h < l) from
          fun bad => bad.elim positive (Nat.not_lt_of_ge ordered)),
        ite_eq_right (Nat.not_le_of_gt upper), ite_eq_right (Nat.not_lt_of_ge lower)]

example : classify 100 5 105 105 = .within := by decide
example : classify 100 5 106 106 = .regression := by decide
example : classify 100 5 104 106 = .uncertain := by decide
example : classify 0 5 0 0 = .invalid := by decide
example : classify 100 5 106 104 = .invalid := by decide

#print axioms within_bound
#print axioms regression_bound
#print axioms uncertain_iff

end Factory.Cost
