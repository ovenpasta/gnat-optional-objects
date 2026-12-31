with Opt_Inherit_H;
package Opt_Inherit_D is
   --  D completes a private type
   type T is private;
   procedure Dump (X : null or T);
   function Mk (K : Integer) return T;
   type TS is private;
   procedure Go;
   type Incm;
   procedure Take (X : null or Incm);
   type Incm is new Opt_Inherit_H.Rec;
   type V is private;
private
   type T is new Opt_Inherit_H.Rec;
   type TS is new Opt_Inherit_H.Priv2;
   type V is new Opt_Inherit_H.Rec;
   procedure Show (X : null or V);
end Opt_Inherit_D;
