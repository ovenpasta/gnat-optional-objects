--  A library package with a generic nested in it, using types of this unit

package Opt_Gp_Outer is
   type Shade is (Light, Dark);

   procedure Plain (X : null or Shade);
   --  Outside of the generic unit

   generic
   package Inner is
      V : null or Shade;
      procedure Set (X : null or Shade);
      function Get return null or Shade;
   end Inner;

   W : null or Shade := Dark;
   --  Declared between the spec and the body of Inner
end Opt_Gp_Outer;
