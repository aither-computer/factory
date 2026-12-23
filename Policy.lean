namespace Factory.Policy

variable {Subject : Type}

/-- The protected evaluator supplies the subject, base and previously admitted
    gates. An extension adds a predicate, never a replacement input. -/
def accepts (base : Subject → Prop) : List (Subject → Prop) → Subject → Prop
  | [], x => base x
  | gate :: rest, x => accepts base rest x ∧ gate x

/-- Any finite sequence of additions preserves the entire incumbent decision. -/
theorem preserves (base : Subject → Prop) (prior extra : List (Subject → Prop))
    (x : Subject) (h : accepts base (extra ++ prior) x) : accepts base prior x := by
  induction extra with
  | nil => exact h
  | cons gate rest ih => exact ih h.1

/-- A pass requires the original predicate and every added gate, and those
    facts suffice. This excludes an implementation that always says no. -/
theorem exact_gates (base : Subject → Prop) (gates : List (Subject → Prop))
    (x : Subject) :
    accepts base gates x ↔ base x ∧ ∀ gate ∈ gates, gate x := by
  induction gates with
  | nil =>
    constructor
    · exact fun h => ⟨h, fun _ impossible => nomatch impossible⟩
    · exact fun h => h.1
  | cons first rest ih =>
    constructor
    · intro h
      obtain ⟨original, previous⟩ := ih.mp h.1
      refine ⟨original, ?_⟩
      intro gate member
      cases member with
      | head => exact h.2
      | tail _ m => exact previous gate m
    · intro h
      exact ⟨ih.mpr ⟨h.1, fun gate m => h.2 gate (.tail first m)⟩, h.2 first (by apply List.Mem.head)⟩

-- An overfit extension accepts everything. A new restriction rejects 2.
example : ¬ accepts (fun n : Nat => n < 3) [fun _ => True] 3 := fun h => (by decide : ¬ (3 < 3)) h.1
example : ¬ accepts (fun n : Nat => n < 3) [fun n => n < 2] 2 := fun h => (by decide : ¬ (2 < 2)) h.2
example : accepts (fun n : Nat => n < 3) [fun n => n < 2, fun _ => True] 1 :=
  ⟨⟨(by decide : 1 < 3), trivial⟩, by decide⟩

#print axioms preserves
#print axioms exact_gates

end Factory.Policy
