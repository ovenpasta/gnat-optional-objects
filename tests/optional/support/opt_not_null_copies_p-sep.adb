separate (Opt_Not_Null_Copies_P)
procedure Sep (X : not null Opt_Int; R : out not null Opt_Int) is
begin
   R := X;
end Sep;
