#include "CalTacticalRules.h"

bool FCalTacticalRules::ValidCell(FIntPoint Cell) const
{
    return Cell.X >= 0 && Cell.Y >= 0 && Cell.X < Width && Cell.Y < Depth;
}

bool FCalTacticalRules::Blocked(FIntPoint Cell) const
{
    return Cell == FIntPoint(3,2) || Cell == FIntPoint(4,4);
}

int32 FCalTacticalRules::Elevation(FIntPoint Cell) const { return Cell.X >= 5 && Cell.Y <= 1 ? 1 : 0; }
int32 FCalTacticalRules::Distance(FIntPoint A, FIntPoint B) { return FMath::Abs(A.X-B.X) + FMath::Abs(A.Y-B.Y); }

TArray<FIntPoint> FCalTacticalRules::Path(FIntPoint Start, FIntPoint Goal, FIntPoint Occupied, int32 Range) const
{
    const FIntPoint Neighbors[] = {{1,0},{0,1},{-1,0},{0,-1}};
    if (!ValidCell(Goal) || Blocked(Goal) || Goal == Occupied || Distance(Start,Goal) > Range) { return {}; }
    TArray<FIntPoint> Frontier{Start};
    TMap<FIntPoint,FIntPoint> Previous{{Start,Invalid}};
    TMap<FIntPoint,int32> Depths{{Start,0}};
    for (int32 Index = 0; Index < Frontier.Num(); ++Index)
    {
        const FIntPoint Cell = Frontier[Index];
        const int32 Steps = Depths.FindChecked(Cell);
        if (Cell == Goal) { break; }
        if (Steps == Range) { continue; }
        for (const FIntPoint Offset : Neighbors)
        {
            const FIntPoint Next = Cell + Offset;
            if (!ValidCell(Next) || Blocked(Next) || Next == Occupied || Previous.Contains(Next) ||
                FMath::Abs(Elevation(Cell)-Elevation(Next)) > 1) { continue; }
            Previous.Add(Next,Cell);
            Depths.Add(Next,Steps+1);
            Frontier.Add(Next);
        }
    }
    TArray<FIntPoint> Result;
    if (!Previous.Contains(Goal)) { return Result; }
    for (FIntPoint Cell=Goal; Cell != Start; Cell=Previous.FindChecked(Cell)) { Result.Insert(Cell,0); }
    return Result;
}

FIntPoint FCalTacticalRules::PlannedPosition() const
{
    return PlannedPath.IsEmpty() ? Player : PlannedPath.Last();
}

bool FCalTacticalRules::CanMove(FIntPoint Destination) const
{
    return !bMoved && PlannedPath.IsEmpty() && !PlannedAction.IsSet() && !Path(Player,Destination,Enemy,MoveRange).IsEmpty();
}

bool FCalTacticalRules::QueueMove(FIntPoint Destination)
{
    if (!CanMove(Destination)) { return false; }
    PlannedPath = Path(Player,Destination,Enemy,MoveRange);
    return true;
}

int32 FCalTacticalRules::Damage(ECalOrder Action) const
{
    if (Action != ECalOrder::Slash && Action != ECalOrder::Thrust) { return 0; }
    return (Action == ECalOrder::Thrust ? 10 : 7) + Elevation(PlannedPosition()) - Elevation(Enemy);
}

bool FCalTacticalRules::QueueAction(ECalOrder Action)
{
    if (bActed || PlannedAction.IsSet()) { return false; }
    const int32 Range = Distance(PlannedPosition(),Enemy);
    switch (Action)
    {
    case ECalOrder::Slash: if (Range != 1) { return false; } break;
    case ECalOrder::Thrust: if (Spirit < 2 || Range == 0 || Range > 2) { return false; } break;
    case ECalOrder::Guard: break;
    case ECalOrder::Tonic: if (Tonics <= 0 || Health >= FullHealth) { return false; } break;
    default: return false;
    }
    PlannedAction = Action;
    return true;
}

bool FCalTacticalRules::Undo()
{
    if (PlannedAction.IsSet()) { PlannedAction.Reset(); return true; }
    if (!PlannedPath.IsEmpty()) { PlannedPath.Reset(); return true; }
    return false;
}

bool FCalTacticalRules::ExecuteAction()
{
    if (!PlannedAction.IsSet()) { return false; }
    const ECalOrder Action = PlannedAction.GetValue();
    PlannedAction.Reset();
    const int32 Hit = Damage(Action);
    EnemyHealth = FMath::Max(0,EnemyHealth-Hit);
    if (Action == ECalOrder::Thrust) { Spirit -= 2; }
    if (Action == ECalOrder::Guard) { bGuard = true; }
    if (Action == ECalOrder::Tonic) { --Tonics; Health = FMath::Min(FullHealth,Health+12); }
    bActed = true;
    return true;
}

void FCalTacticalRules::NextTurn()
{
    ++Turn;
    PlannedPath.Reset();
    PlannedAction.Reset();
    bMoved = bActed = bGuard = false;
}
