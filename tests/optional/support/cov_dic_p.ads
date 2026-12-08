with Cov_Pk; use Cov_Pk;
package Cov_Dic_P is
   type D is private with Default_Initial_Condition => Use_SB (X.S);
private
   type D is record C : Integer := 0; end record;
end Cov_Dic_P;
