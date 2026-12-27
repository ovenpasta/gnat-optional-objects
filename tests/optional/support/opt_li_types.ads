package Opt_Li_Types is
   type R is record C : Integer; end record;
   subtype Opt is null or R;
   subtype Str is null or String;
end Opt_Li_Types;
