package Cov_Uag_P is
   type Box is record
      Count : Natural := 0;
      Last  : Character := ' ';
   end record
     with Aggregate => (Empty => Empty, Add_Unnamed => Add);
   function Empty return Box is ((0, ' '));
   procedure Add (B : in out Box; C : Character);
end Cov_Uag_P;
