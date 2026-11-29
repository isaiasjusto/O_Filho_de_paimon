#include "CalTacticalTrial.h"
#include "CoastCharacter.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/StaticMesh.h"
#include "Engine/GameViewportClient.h"
#include "HAL/FileManager.h"
#include "Misc/Paths.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "GameFramework/PlayerController.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "Misc/CommandLine.h"
#include "Misc/Parse.h"

namespace
{
constexpr double TileSize = 123.0;
const FLinearColor Stone(.12,.16,.21);
const FLinearColor Ash(.030,.032,.037);
const FLinearColor Reach(.12,.25,.27);
const FLinearColor Path(.29,.36,.27);
const FLinearColor Iron(.56,.16,.12);
const FLinearColor Bronze(.48,.27,.094);
}

ACalTacticalTrial::ACalTacticalTrial()
{
    RootComponent = CreateDefaultSubobject<USceneComponent>(TEXT("Arena"));
    PrimaryActorTick.bCanEverTick=true;
}

FVector ACalTacticalTrial::CellLocation(FIntPoint Cell) const
{
    return GetActorLocation() + FVector(Cell.X*TileSize, Cell.Y*TileSize, Rules.Elevation(Cell)*36.0);
}

void ACalTacticalTrial::Start(ACoastCharacter& Character)
{
    Pawn = &Character;
    Controller = Cast<APlayerController>(Pawn->GetController());
    ReturnSpot = Pawn->GetActorLocation();
    Pawn->TacticalTrial = this;
    if (Controller) { Controller->bShowMouseCursor=true; Controller->bEnableClickEvents=true; }
    Pawn->GetCharacterMovement()->DisableMovement();
    Pawn->SetOrbitPreset(-48,-61,1320);
    Pawn->SetActorLocation(CellLocation(Rules.Player)+FVector(0,0,73));
    Pawn->bHasLastLocation=false;
    bAudit=FParse::Param(FCommandLine::Get(),TEXT("CalTacticsAudit"));
    if (bAudit && FParse::Param(FCommandLine::Get(),TEXT("CalTacticsEvidence")))
    {
        AuditFolder=FPaths::ConvertRelativePathToFull(FPaths::ProjectSavedDir()/TEXT("Screenshots/Phase4Tactics"));
        IFileManager::Get().MakeDirectory(*AuditFolder,true);
    }

    UStaticMesh* Cube = LoadObject<UStaticMesh>(nullptr,TEXT("/Engine/BasicShapes/Cube.Cube"));
    UStaticMesh* Sphere = LoadObject<UStaticMesh>(nullptr,TEXT("/Engine/BasicShapes/Sphere.Sphere"));
    UMaterialInterface* Base = LoadObject<UMaterialInterface>(nullptr,TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"));
    const auto Piece = [&](USceneComponent* Parent, UStaticMesh* Mesh, FVector Relative, FVector Scale, FLinearColor Tint)
    {
        UStaticMeshComponent* Component = NewObject<UStaticMeshComponent>(this);
        Component->SetupAttachment(Parent);
        Component->SetStaticMesh(Mesh);
        Component->SetRelativeLocation(Relative);
        Component->SetRelativeScale3D(Scale);
        Component->SetCollisionEnabled(ECollisionEnabled::NoCollision);
        Component->RegisterComponent();
        UMaterialInstanceDynamic* Material = UMaterialInstanceDynamic::Create(Base,Component);
        Material->SetVectorParameterValue(TEXT("Color"),Tint);
        Component->SetMaterial(0,Material);
        return Material;
    };
    for (int32 Y=0; Y<Rules.Depth; ++Y)
    {
        for (int32 X=0; X<Rules.Width; ++X)
        {
            const FIntPoint Cell(X,Y);
            const FVector Local = CellLocation(Cell)-GetActorLocation();
            Tiles.Add(Piece(RootComponent,Cube,Local-FVector(0,0,8),FVector(1.18,1.18,.16),Stone));
            if (Rules.Blocked(Cell))
            {
                Piece(RootComponent,Cube,Local+FVector(0,0,43),FVector(.70,.68,.86),Ash);
                Piece(RootComponent,Cube,Local+FVector(0,0,91),FVector(.78,.76,.12),Bronze*.56);
            }
        }
    }

    EnemyBody=NewObject<USceneComponent>(this);
    EnemyBody->SetupAttachment(RootComponent);
    EnemyBody->RegisterComponent();
    EnemyBody->SetWorldLocation(CellLocation(Rules.Enemy));
    const FLinearColor Hide(.054,.022,.037);
    Piece(EnemyBody,Sphere,FVector(0,0,39),FVector(.72,.43,.53),Hide);
    Piece(EnemyBody,Sphere,FVector(-35,0,60),FVector(.44,.39,.45),Ash);
    Piece(EnemyBody,Sphere,FVector(-56,-11,63),FVector(.10,.12,.13),Bronze*3.0);
    Piece(EnemyBody,Sphere,FVector(-56,11,63),FVector(.10,.12,.13),Bronze*3.0);
    for (double Side : {-1.0,1.0})
    {
        for (double X : {-31.0,9.0,27.0})
        {
            Piece(EnemyBody,Sphere,FVector(X,Side*25,29),FVector(.20,.39,.18),Hide);
            Piece(EnemyBody,Sphere,FVector(X-6,Side*42,15),FVector(.22,.12,.30),Ash);
        }
    }
    Notice=TEXT("Selecione Rávio com E ou A.");
    RefreshTiles();
}

void ACalTacticalTrial::RefreshTiles()
{
    for (int32 Y=0; Y<Rules.Depth; ++Y)
    {
        for (int32 X=0; X<Rules.Width; ++X)
        {
            const FIntPoint Cell(X,Y);
            FLinearColor Tint = Rules.Blocked(Cell) ? Ash : Stone*(1.0+.11*((X+Y)%2));
            if (Phase == EPhase::MovingCursor && Rules.CanMove(Cell)) { Tint=Reach; }
            if (Rules.PlannedPath.Contains(Cell)) { Tint=Path; }
            if (Cell==Rules.Enemy || Cell==Rules.Player) { Tint=Cell==Rules.Enemy ? Iron : Reach; }
            if (Cell==Cursor && (Phase==EPhase::Select || Phase==EPhase::MovingCursor)) { Tint=Bronze; }
            Tiles[Y*Rules.Width+X]->SetVectorParameterValue(TEXT("Color"),Tint);
        }
    }
}

TArray<FText> ACalTacticalTrial::GetCommands() const
{
    if (Phase != EPhase::Commands || Rules.Finished()) { return {}; }
    return {NSLOCTEXT("CalBattle","Move","Mover"),NSLOCTEXT("CalBattle","Slash","Corte simples"),
        NSLOCTEXT("CalBattle","Guard","Defender"),NSLOCTEXT("CalBattle","Thrust","Estocada · 2 PE"),
        NSLOCTEXT("CalBattle","Tonic","Item · Tônico"),NSLOCTEXT("CalBattle","Execute","Executar fila"),
        NSLOCTEXT("CalBattle","Undo","Desfazer último"),NSLOCTEXT("CalBattle","End","Encerrar turno")};
}

FString ACalTacticalTrial::GetStatus() const
{
    const int32 Preview=Rules.PlannedAction.IsSet() ? Rules.Damage(Rules.PlannedAction.GetValue()) : 0;
    return FString::Printf(TEXT("Turno %d · Rávio %d PV / %d PE · Rastejante %d PV\nFila: %d passos · dano previsto %d · tônicos %d"),
        Rules.Turn,Rules.Health,Rules.Spirit,Rules.EnemyHealth,Rules.PlannedPath.Num(),Preview,Rules.Tonics);
}

void ACalTacticalTrial::SelectCommand(int32 Index)
{
    if (!GetCommands().IsValidIndex(Index)) { return; }
    MenuIndex=Index;
    const ECalOrder Order=static_cast<ECalOrder>(Index);
    switch (Order)
    {
    case ECalOrder::Move:
        Phase=EPhase::MovingCursor;
        Cursor=Rules.PlannedPosition();
        Notice=TEXT("Setas ou direcional para escolher a casa. E / A confirma, Esc / B cancela.");
        break;
    case ECalOrder::Execute:
        if (!Rules.PlannedPath.IsEmpty())
        {
            Travel=Rules.PlannedPath;
            BeginMove(false);
        }
        else if (Rules.PlannedAction.IsSet())
        {
            Phase=EPhase::PlayerAction;
            PhaseTime=0;
        }
        else { Notice=TEXT("A fila está vazia."); }
        break;
    case ECalOrder::Undo:
        Notice=Rules.Undo() ? TEXT("Última ordem removida.") : TEXT("Não há ordens pendentes.");
        break;
    case ECalOrder::EndTurn:
        if (Rules.PlannedAction.IsSet() || !Rules.PlannedPath.IsEmpty()) { Notice=TEXT("Execute ou desfaça as ordens pendentes."); }
        else { EndTurn(); }
        break;
    default:
        Notice=Rules.QueueAction(Order) ? TEXT("Ação na fila. Execute para confirmar.") : TEXT("Ação indisponível nesta posição.");
        break;
    }
    RefreshTiles();
}

void ACalTacticalTrial::TryConfirm()
{
    if (Rules.Finished()) { Exit(); return; }
    if (Phase==EPhase::Select)
    {
        if (Cursor==Rules.Player) { Phase=EPhase::Commands; Notice=TEXT("Planeje um movimento e uma ação."); }
    }
    else if (Phase==EPhase::MovingCursor)
    {
        if (Rules.QueueMove(Cursor)) { Phase=EPhase::Commands; Notice=TEXT("Movimento na fila."); }
        else { Notice=TEXT("Casa bloqueada ou fora de alcance."); }
    }
    else if (Phase==EPhase::Commands) { SelectCommand(MenuIndex); }
    RefreshTiles();
}

void ACalTacticalTrial::BeginMove(bool bEnemy)
{
    Phase=bEnemy ? EPhase::EnemyWalk : EPhase::Move;
    SegmentStart=CellLocation(bEnemy ? Rules.Enemy : Rules.Player);
    PhaseTime=0;
    TravelIndex=0;
}

void ACalTacticalTrial::FinishPlayerAction()
{
    const int32 Before=Rules.EnemyHealth;
    Rules.ExecuteAction();
    const int32 Hit=Before-Rules.EnemyHealth;
    EnemyBody->SetVisibility(Rules.EnemyHealth>0,true);
    Notice=Rules.Finished() ? TEXT("Vitória. E / A retorna à aldeia.") : FString::Printf(TEXT("Ação resolvida. Dano: %d."),Hit);
    Phase=EPhase::Commands;
    RefreshTiles();
}

void ACalTacticalTrial::EndTurn()
{
    const FIntPoint Neighbors[] = {{1,0},{0,1},{-1,0},{0,-1}};
    Travel.Reset();
    for (const FIntPoint Offset : Neighbors)
    {
        const auto Candidate=Rules.Path(Rules.Enemy,Rules.Player+Offset,Rules.Player,5);
        if (!Candidate.IsEmpty() && (Travel.IsEmpty() || Candidate.Num()<Travel.Num())) { Travel=Candidate; }
    }
    if (FCalTacticalRules::Distance(Rules.Player,Rules.Enemy)==1 || Travel.IsEmpty())
    {
        Phase=EPhase::EnemyAttack;
        PhaseTime=0;
        return;
    }
    if (Travel.Num()>3) { Travel.SetNum(3); }
    BeginMove(true);
}

void ACalTacticalTrial::FinishEnemyTurn()
{
    const bool bHit=FCalTacticalRules::Distance(Rules.Player,Rules.Enemy)==1;
    if (bHit) { Rules.Health=FMath::Max(0,Rules.Health-(Rules.bGuard ? 2 : 5)); }
    Rules.NextTurn();
    Phase=EPhase::Commands;
    Notice=Rules.Finished() ? TEXT("Rávio caiu. E / A retorna à aldeia.") : TEXT("Rávio pode agir novamente.");
    RefreshTiles();
}

void ACalTacticalTrial::Exit()
{
    Pawn->TacticalTrial=nullptr;
    Pawn->SetMenuCursorVisible();
    Pawn->SetActorLocation(ReturnSpot);
    Pawn->bHasLastLocation=false;
    Pawn->GetCharacterMovement()->SetMovementMode(MOVE_Walking);
    Pawn->ConfigureHarborCamera();
    Destroy();
}

void ACalTacticalTrial::Tick(float DeltaSeconds)
{
    Super::Tick(DeltaSeconds);
    if (!Pawn || !Controller) { return; }
    if (bAudit)
    {
        if (FScreenshotRequest::IsScreenshotRequested()) { return; }
        Audit();
        if (!AuditFolder.IsEmpty() && AuditTickCount <= 232)
        {
            const FString Name=FString::Printf(TEXT("Frame_%04d.png"),AuditTickCount);
            FScreenshotRequest::RequestScreenshot(AuditFolder/Name,true,false);
        }
    }

    const auto Pressed = [&](const FKey& PC,const FKey& Pad)
    {
        return Controller->WasInputKeyJustPressed(PC) || Controller->WasInputKeyJustPressed(Pad);
    };
    const bool bUp=Pressed(EKeys::Up,EKeys::Gamepad_DPad_Up);
    const bool bDown=Pressed(EKeys::Down,EKeys::Gamepad_DPad_Down);
    const bool bConfirm=Pressed(EKeys::E,EKeys::Gamepad_FaceButton_Bottom) || Controller->WasInputKeyJustPressed(EKeys::Enter);
    const bool bCancel=Pressed(EKeys::Escape,EKeys::Gamepad_FaceButton_Right);
    if (Phase == EPhase::MovingCursor || Phase == EPhase::Select)
    {
        Cursor.X=FMath::Clamp(Cursor.X + int32(Pressed(EKeys::Right,EKeys::Gamepad_DPad_Right)) -
            int32(Pressed(EKeys::Left,EKeys::Gamepad_DPad_Left)),0,Rules.Width-1);
        Cursor.Y=FMath::Clamp(Cursor.Y + int32(bDown)-int32(bUp),0,Rules.Depth-1);
        if (bCancel) { Phase=EPhase::Commands; }
        if (bConfirm) { TryConfirm(); }
        RefreshTiles();
    }
    else if (Phase == EPhase::Commands)
    {
        MenuIndex=FMath::Clamp(MenuIndex + int32(bDown)-int32(bUp),0,7);
        if (bCancel && !Rules.Undo()) { Exit(); return; }
        if (bConfirm) { TryConfirm(); return; }
    }
    else if (Phase == EPhase::Move || Phase == EPhase::EnemyWalk)
    {
        const bool bEnemy=Phase==EPhase::EnemyWalk;
        PhaseTime+=DeltaSeconds;
        const FVector End=CellLocation(Travel[TravelIndex]);
        FVector At=FMath::Lerp(SegmentStart,End,FMath::Clamp(PhaseTime/.30f,0.f,1.f));
        if (bEnemy) { EnemyBody->SetWorldLocation(At); }
        else { Pawn->SetActorLocation(At+FVector(0,0,73)); }
        if (PhaseTime>=.30f)
        {
            PhaseTime=0;
            SegmentStart=End;
            if (++TravelIndex==Travel.Num())
            {
                if (bEnemy) { Rules.Enemy=Travel.Last(); Phase=EPhase::EnemyAttack; }
                else
                {
                    Rules.Player=Travel.Last();
                    Rules.bMoved=true;
                    Rules.PlannedPath.Reset();
                    Phase=Rules.PlannedAction.IsSet() ? EPhase::PlayerAction : EPhase::Commands;
                    Notice=TEXT("Movimento concluído.");
                }
                RefreshTiles();
            }
        }
    }
    else
    {
        const bool bEnemy=Phase==EPhase::EnemyAttack;
        const bool bLunge=bEnemy ? FCalTacticalRules::Distance(Rules.Player,Rules.Enemy)==1
            : Rules.PlannedAction.IsSet() && Rules.Damage(Rules.PlannedAction.GetValue())>0;
        PhaseTime+=DeltaSeconds;
        const FVector Start=CellLocation(bEnemy ? Rules.Enemy : Rules.Player);
        const FVector End=CellLocation(bEnemy ? Rules.Player : Rules.Enemy);
        const float Progress=FMath::Clamp(PhaseTime/.44f,0.f,1.f);
        const FVector At=Start+(End-Start).GetSafeNormal2D()*(bLunge ? 51.0*FMath::Sin(UE_PI*Progress) : 0.0);
        if (bEnemy) { EnemyBody->SetWorldLocation(At); }
        else { Pawn->SetActorLocation(At+FVector(0,0,73)); }
        if (Progress>=1.0f)
        {
            if (bEnemy) { FinishEnemyTurn(); }
            else { FinishPlayerAction(); }
        }
    }
}

void ACalTacticalTrial::Audit()
{
    ++AuditTickCount;
    if (AuditTickCount==25 && Phase==EPhase::Select)
    {
        TryConfirm();
        const bool bQueue=Rules.QueueMove(FIntPoint(3,3));
        const bool bUndo=Rules.Undo() && Rules.Player==FIntPoint(1,3);
        const bool bReject=!Rules.QueueMove(FIntPoint(3,2));
        const bool bRequeue=Rules.QueueMove(FIntPoint(4,3)) && Rules.QueueAction(ECalOrder::Thrust);
        UE_LOG(LogTemp,Display,TEXT("CAL_TACTICS_PLAN queue=%d undo=%d obstacle=%d both=%d"),bQueue,bUndo,bReject,bRequeue);
        Notice=TEXT("Prévia: três passos e uma Estocada.");
        RefreshTiles();
    }
    else if (AuditTickCount==82 && Phase==EPhase::Commands)
    {
        SelectCommand(int32(ECalOrder::Execute));
    }
    else if (AuditTickCount>=145 && Phase==EPhase::Commands && Rules.Turn==1 && Rules.bActed)
    {
        UE_LOG(LogTemp,Display,TEXT("CAL_TACTICS_EXECUTED pv=%d pe=%d moved=%d"),Rules.EnemyHealth,Rules.Spirit,Rules.bMoved);
        EndTurn();
    }
    else if (AuditTickCount>=233)
    {
        const bool bPass=Phase==EPhase::Commands && Rules.Turn==2 && Rules.Health==37 && Rules.EnemyHealth==8 && Rules.Spirit==16;
        UE_LOG(LogTemp,Display,TEXT("CAL_TACTICS_TURN turn=%d pv=%d verified=%d"),Rules.Turn,Rules.Health,bPass);
        RequestEngineExit(TEXT("Phase 4 tactical trial audit complete"));
    }
}
