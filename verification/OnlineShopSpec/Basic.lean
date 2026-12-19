namespace OnlineShopSpec

inductive Role where
  | consumator
  | producator
  deriving DecidableEq, Repr

def canPublish : Role -> Bool
  | .consumator => false
  | .producator => true

theorem consumer_cannot_publish : canPublish .consumator = false := rfl

theorem publish_requires_producer (r : Role) :
    canPublish r = true -> r = .producator := by
  cases r <;> simp [canPublish]

end OnlineShopSpec
