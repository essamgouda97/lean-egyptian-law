/-!
# Norms

Many articles set no number. They give someone a right, put a duty on someone, or forbid
something. Each one is written as a `Norm`: the article, what kind of rule it is, who it is
for, and the rule in plain words. The official text sits next to it in the rule records.
-/

namespace EgLaw

/-- What an article does. -/
inductive Kind where
  | right        -- someone may claim something
  | duty         -- someone must do something
  | prohibition  -- something must not be done
  | amount       -- the article fixes a number
  deriving DecidableEq, Repr

/-- One rule from one article, in plain words. -/
structure Norm where
  article : Nat
  kind : Kind
  forWhom : String
  says : String
  deriving Repr

end EgLaw
