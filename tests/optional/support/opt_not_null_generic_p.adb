package body Opt_Not_Null_Generic_P is
   package body Counter is
      function Next (X : not null Opt_Good) return not null Opt_Good is
         R : not null Opt_Good range 0 .. 99 := X;
      begin
         return R + 1;
      end Next;
      function Keep (X : Opt_Good) return Opt_Good is
         R : Opt_Good range 1 .. 10 := X;
      begin
         return R;
      end Keep;
   end Counter;

   package body Local is
      function Value (X : Opt_T; Default : not null Opt_T)
        return not null Opt_T is
      begin
         if X = null then
            return Default;
         end if;
         return R : not null Opt_T := X do
            null;
         end return;
      end Value;
   end Local;

   package body Mixed is
      procedure Set (V : not null Integer) is
      begin
         X := V;
         Y := V;
      end Set;
   end Mixed;

   function Twice (X : not null Opt_Good) return not null Opt_Good is
     (F (F (X)));
end Opt_Not_Null_Generic_P;
