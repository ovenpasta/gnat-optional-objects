--  Helper for opt_xu_reject.ads: the private part of a child unit sees the
--  private part of its parent, including an incomplete type completed in
--  the body of the parent and the full view of a private type

package Opt_Xu_Kinds.Child is
private
   X : null or Hidden;
   Y : null or Priv;
end Opt_Xu_Kinds.Child;
