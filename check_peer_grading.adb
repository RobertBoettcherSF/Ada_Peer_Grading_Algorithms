--  Differential check of Peer_Grading against independent references (fixed seed 4242).
--  Median reference: the k-th smallest value found by counting (no sorting).
--  Arrays start at random indices, because Submission_Array allows any Integer bounds.
with Ada.Text_IO;       use Ada.Text_IO;
with Ada.Command_Line;
with Peer_Grading;      use Peer_Grading;

procedure Check_Peer_Grading is
   type U64 is mod 2**64;
   State : U64 := 4242;
   function Rand (N : Positive) return Natural is
   begin
      State := State * 6364136223846793005 + 1442695040888963407;
      return Natural ((State / 2**33) mod U64 (N));
   end Rand;

   Cases, Mean_Fails, Median_Fails, Assign_Fails : Natural := 0;
begin
   for Iter in 1 .. 3000 loop
      declare
         N     : constant Positive := 1 + Rand (12);
         First : constant Integer := Rand (7) - 3;           --  -3 .. 3
         S     : Submission_Array (First .. First + N - 1);
         Vals  : array (1 .. N) of Float;
         Sum   : Long_Float := 0.0;
         Ref_Median, Ref_Mean : Float;
      begin
         for I in S'Range loop
            S (I).Grade := Float (Rand (21)) * 5.0;           --  0, 5, ..., 100
            Vals (I - First + 1) := S (I).Grade;
            Sum := Sum + Long_Float (S (I).Grade);
         end loop;
         Ref_Mean := Float (Sum / Long_Float (N));
         --  k-th smallest by counting
         declare
            function Kth (K : Positive) return Float is
            begin
               for A in Vals'Range loop
                  declare Less, Eq : Natural := 0;
                  begin
                     for B in Vals'Range loop
                        if Vals (B) < Vals (A) then Less := Less + 1;
                        elsif Vals (B) = Vals (A) then Eq := Eq + 1; end if;
                     end loop;
                     if Less < K and then K <= Less + Eq then return Vals (A); end if;
                  end;
               end loop;
               raise Program_Error;
            end Kth;
         begin
            Ref_Median := (if N mod 2 = 1 then Kth (N / 2 + 1)
                           else (Kth (N / 2) + Kth (N / 2 + 1)) / 2.0);
         end;
         Cases := Cases + 1;
         if abs (Calculate_Mean_Grade (S) - Ref_Mean) > 0.01 then Mean_Fails := Mean_Fails + 1; end if;
         declare Got : Float; Ok : Boolean := True;
         begin
            begin
               Got := Calculate_Median_Grade (S);
               Ok := Got = Ref_Median;
            exception
               when others => Ok := False;
            end;
            if not Ok then
               Median_Fails := Median_Fails + 1;
               if Median_Fails <= 3 then
                  Put_Line ("MEDIAN MISMATCH first index" & Integer'Image (First) & " n" & Integer'Image (N)
                            & " expected" & Float'Image (Ref_Median));
               end if;
            end if;
         end;
         declare
            Copy : Submission_Array := S;
            G : constant Grader_Array (1 .. 1) := [1 => (Id => 1)];
         begin
            Assign_Grades (Copy, G);
            for I in S'Range loop
               if Copy (I).Grade /= (if S (I).Grade = 0.0 then 75.0 else S (I).Grade) then
                  Assign_Fails := Assign_Fails + 1;
               end if;
            end loop;
         end;
      end;
   end loop;
   Put_Line ("cases" & Natural'Image (Cases) & " mean mismatches" & Natural'Image (Mean_Fails)
             & " median mismatches" & Natural'Image (Median_Fails)
             & " assign mismatches" & Natural'Image (Assign_Fails));
   if Mean_Fails + Median_Fails + Assign_Fails > 0 then
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
   end if;
end Check_Peer_Grading;
