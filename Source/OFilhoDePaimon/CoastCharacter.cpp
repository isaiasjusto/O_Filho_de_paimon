#include "CoastCharacter.h"
#include "CalOrbitArm.h"
#include "CalDialogue.h"
#include "CalResident.h"
#include "Kismet/GameplayStatics.h"
#include "Misc/ConfigCacheIni.h"
#include "Sound/SoundBase.h"

#include "Camera/CameraComponent.h"
#include "Camera/PlayerCameraManager.h"
#include "Components/CapsuleComponent.h"
#include "Components/SkeletalMeshComponent.h"
#include "EnhancedInputComponent.h"
#include "EnhancedInputSubsystems.h"
#include "Engine/LocalPlayer.h"
#include "EngineUtils.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "GameFramework/PlayerController.h"
#include "GameFramework/SpringArmComponent.h"
#include "InputAction.h"
#include "InputCoreTypes.h"
#include "InputMappingContext.h"
#include "InputModifiers.h"
#include "PaperFlipbook.h"
#include "PaperFlipbookComponent.h"
#include "TimerManager.h"

namespace
{
constexpr float WalkSpeed = 225.0f;
constexpr float RunSpeed = 385.0f;
}

ACoastCharacter::ACoastCharacter()
{
    PrimaryActorTick.bCanEverTick = true;
    GetCapsuleComponent()->InitCapsuleSize(27.0f, 73.0f);
    GetCharacterMovement()->MaxWalkSpeed = WalkSpeed;
    GetCharacterMovement()->MaxAcceleration = 1350.0f;
    GetCharacterMovement()->BrakingDecelerationWalking = 1550.0f;

    Figure = CreateDefaultSubobject<UPaperFlipbookComponent>(TEXT("Figure"));
    Figure->SetupAttachment(RootComponent);
    Figure->SetRelativeLocation(FVector(0.0, 0.0, -73.0));
    Figure->SetCollisionEnabled(ECollisionEnabled::NoCollision);
    Figure->SetCastShadow(true);
    Figure->Stop();
    ComparisonModel = CreateDefaultSubobject<USkeletalMeshComponent>(TEXT("ComparisonModel"));
    ComparisonModel->SetupAttachment(RootComponent);
    ComparisonModel->SetRelativeLocation(FVector(0,0,-73));
    ComparisonModel->SetCollisionEnabled(ECollisionEnabled::NoCollision);
    ComparisonModel->SetVisibility(false);

    CameraBoom = CreateDefaultSubobject<UCalOrbitArm>(TEXT("CameraBoom"));
    CameraBoom->SetupAttachment(RootComponent);
    CameraBoom->SetUsingAbsoluteRotation(true);
    CameraBoom->SetRelativeRotation(FRotator(-28.0, -35.0, 0.0));
    CameraBoom->TargetArmLength = 1050.0f;
    CameraBoom->bEnableCameraLag = true;
    CameraBoom->CameraLagSpeed = 5.2f;

    Camera = CreateDefaultSubobject<UCameraComponent>(TEXT("Camera"));
    Camera->SetupAttachment(CameraBoom, USpringArmComponent::SocketName);
    Camera->SetFieldOfView(38.0f);
}

void ACoastCharacter::ConfigureHarborCamera()
{
    SetOrbitPreset(-18.0f,70.0f,1130.0f);
    CameraBoom->TargetArmLength = 1130.0f;
    CameraBoom->TargetOffset = FVector(0.0, 0.0, 101.0);
    CameraBoom->bDoCollisionTest = true;
    CameraBoom->ProbeChannel = ECC_Camera;
    CameraBoom->ProbeSize = 15.0f;
    Figure->SetLightingChannels(true, false, false);
    ComparisonModel->SetLightingChannels(true, false, false);
    Camera->SetFieldOfView(48.0f);
    Camera->PostProcessBlendWeight = 0.0f;
}

void ACoastCharacter::ConfigureRoomCamera()
{
    SetOrbitPreset(-31.0f,106.0f,929.0f);
    CameraBoom->TargetArmLength = 929.0f;
    CameraBoom->TargetOffset = FVector(0.0, 0.0, 128.0);
    Figure->SetLightingChannels(false, true, false);
    ComparisonModel->SetLightingChannels(false, true, false);
    Camera->SetFieldOfView(53.0f);
    Camera->PostProcessSettings.bOverride_AutoExposureBias = true;
    Camera->PostProcessSettings.AutoExposureBias = -2.0f;
    Camera->PostProcessBlendWeight = 1.0f;
}

void ACoastCharacter::EnableVillage()
{
    bVillageEnabled = true;
    GConfig->GetFloat(TEXT("Cal.Camera"), TEXT("Sensitivity"), OrbitSensitivity, GGameUserSettingsIni);
    OrbitSensitivity = FMath::Clamp(OrbitSensitivity,.35f,2.5f);
    ResidentDialogues = LoadObject<UDataTable>(nullptr,TEXT("/Game/BecoDaCal/Characters/DT_Moradores.DT_Moradores"));
    const FName MarkerTags[] = {TEXT("CalTavernDoor"), TEXT("CalTavernOutside"), TEXT("CalTavernInside"),
        TEXT("CalTavernExit"), TEXT("CalSaltDoor"), TEXT("CalNetDoor")};
    for (TActorIterator<AActor> Marker(GetWorld()); Marker; ++Marker)
    {
        for (const FName Tag : MarkerTags)
        {
            if (Marker->ActorHasTag(Tag))
            {
                VillageMarkers.Add(Tag, *Marker);
            }
        }
    }
    ConfigureHarborCamera();
    const ECoastFacing Directions[] = {ECoastFacing::South, ECoastFacing::North, ECoastFacing::West, ECoastFacing::East};
    const TCHAR* DirectionNames[] = {TEXT("South"),TEXT("North"),TEXT("West"),TEXT("East")};
    for (int32 Index = 0; Index < UE_ARRAY_COUNT(Directions); ++Index)
    {
        const auto Load = [&](const TCHAR* Motion)
        {
            const FString Name = FString::Printf(TEXT("FB_Ravio_%s_%s"),DirectionNames[Index],Motion);
            const FString Path = TEXT("/Game/BecoDaCal/Characters/") + Name + TEXT(".") + Name;
            return LoadObject<UPaperFlipbook>(nullptr,*Path);
        };
        FCoastDirectionArt& Art = DirectionArt.FindOrAdd(Directions[Index]);
        Art.Idle = Load(TEXT("Idle"));
        Art.Walk = Load(TEXT("Walk"));
        Art.Run = Load(TEXT("Run"));
    }
    EnableModelComparison();
    const bool bIdleLoaded = DirectionArt.FindChecked(ECoastFacing::South).Idle != nullptr;
    UE_LOG(LogTemp, Display, TEXT("CAL_RAVIO_ACTIVE %s"), bIdleLoaded ? TEXT("yes") : TEXT("no"));
}

const AActor* ACoastCharacter::FindVillageMarker(FName Tag) const
{
    const TWeakObjectPtr<AActor>* Marker = VillageMarkers.Find(Tag);
    return Marker ? Marker->Get() : nullptr;
}

const AActor* ACoastCharacter::NearbyVillageMarker() const
{
    if (!bVillageEnabled)
    {
        return nullptr;
    }

    const FName OutsideTags[] = {TEXT("CalTavernDoor"), TEXT("CalSaltDoor"), TEXT("CalNetDoor")};
    const FName InsideTags[] = {TEXT("CalTavernExit")};
    const TConstArrayView<FName> Search = bInsideTavern ? TConstArrayView<FName>(InsideTags)
        : TConstArrayView<FName>(OutsideTags);
    float BestDistance = FMath::Square(152.0f);
    const AActor* Best = nullptr;
    for (const FName Tag : Search)
    {
        const AActor* Marker = FindVillageMarker(Tag);
        if (!Marker)
        {
            continue;
        }
        const float Distance = FVector::DistSquared2D(GetActorLocation(), Marker->GetActorLocation());
        if (Distance < BestDistance)
        {
            Best = Marker;
            BestDistance = Distance;
        }
    }
    return Best;
}

FText ACoastCharacter::GetVillagePrompt() const
{
    if (GetWorld()->GetTimeSeconds() < FlavorUntil) { return FlavorText; }
    if (IsNearTrail()) { return NSLOCTEXT("CalStory","SignPrompt","E / A   Examinar o poste partido"); }
    if (const ACalResident* Resident = NearbyResident())
    {
        if (const FCalDialogue* Row = ResidentDialogues->FindRow<FCalDialogue>(Resident->GetDialogueId(), TEXT("Interaction"),false))
        {
            return FText::Format(NSLOCTEXT("Cal","Talk","E / A   Conversar com {0}"), Row->Speaker);
        }
    }
    const AActor* Marker = NearbyVillageMarker();
    if (!Marker)
    {
        return FText::GetEmpty();
    }
    if (Marker->ActorHasTag(TEXT("CalTavernDoor")))
    {
        return NSLOCTEXT("Cal", "Enter", "E  Entrar na taverna");
    }
    if (Marker->ActorHasTag(TEXT("CalTavernExit")))
    {
        return NSLOCTEXT("Cal", "Exit", "E  Voltar para o beco");
    }
    if (Marker->ActorHasTag(TEXT("CalSaltDoor")))
    {
        return NSLOCTEXT("Cal", "Salt", "E  Ler o aviso da Casa do Sal");
    }
    return NSLOCTEXT("Cal", "Nets", "E  Observar a Oficina de Redes");
}

bool ACoastCharacter::TryVillageInteraction()
{
    const AActor* Marker = NearbyVillageMarker();
    if (!Marker)
    {
        return false;
    }

    if (Marker->ActorHasTag(TEXT("CalSaltDoor")) || Marker->ActorHasTag(TEXT("CalNetDoor")))
    {
        FlavorText = Marker->ActorHasTag(TEXT("CalSaltDoor"))
            ? NSLOCTEXT("Cal", "SaltSign", "Sal grosso ao peso. A entrega sai na maré baixa.")
            : NSLOCTEXT("Cal", "NetSign", "Redes de arrasto e cordas de cânhamo. Consertos no cais.");
        FlavorUntil = GetWorld()->GetTimeSeconds() + 3.5;
        return true;
    }

    const bool bEntering = !bInsideTavern;
    const AActor* Destination = FindVillageMarker(bEntering ? TEXT("CalTavernInside") : TEXT("CalTavernOutside"));
    if (!Destination || !TeleportTo(Destination->GetActorLocation(), GetActorRotation()))
    {
        return false;
    }

    bInsideTavern = bEntering;
    bHasLastLocation = false;
    GetCharacterMovement()->StopMovementImmediately();
    if (bInsideTavern)
    {
        ConfigureRoomCamera();
    }
    else
    {
        ConfigureHarborCamera();
    }
    CameraBoom->bEnableCameraLag = false;
    GetWorldTimerManager().SetTimerForNextTick([Weak = TWeakObjectPtr<ACoastCharacter>(this)]()
    {
        if (ACoastCharacter* Self = Weak.Get())
        {
            Self->CameraBoom->bEnableCameraLag = true;
        }
    });
    UE_LOG(LogTemp, Display, TEXT("CAL_TAVERN_VISIT %s"), bInsideTavern ? TEXT("entered") : TEXT("exited"));
    return true;
}

void ACoastCharacter::Interact()
{
    if (TacticalTrial) { return; }
    if (HasMenu()) { ActivateMenuItem(MenuIndex); return; }
    if (!HasDialogue() && IsNearTrail())
    {
        RecordStoryEvent(TEXT("AldeiaConcluida"));
        FlavorText = NSLOCTEXT("CalStory","ActOneEnd","A marca continua sob a cal. Ivo tinha razão.");
        FlavorUntil = GetWorld()->GetTimeSeconds() + 6.0;
        return;
    }
    if (!TryResidentInteraction() && !TryVillageInteraction())
    {
        OnInteract();
    }
}

void ACoastCharacter::CreateInput()
{
    if (InputContext)
    {
        return;
    }

    InputContext = NewObject<UInputMappingContext>(this);
    MoveAction = NewObject<UInputAction>(this);
    RunAction = NewObject<UInputAction>(this);
    InteractAction = NewObject<UInputAction>(this);
    MoveAction->ValueType = EInputActionValueType::Axis2D;

    const auto MapDirection = [this](const FKey& Key, bool bVertical, bool bNegative)
    {
        FEnhancedActionKeyMapping& Mapping = InputContext->MapKey(MoveAction, Key);
        if (bVertical)
        {
            auto* Swizzle = NewObject<UInputModifierSwizzleAxis>(InputContext);
            Swizzle->Order = EInputAxisSwizzle::YXZ;
            Mapping.Modifiers.Add(Swizzle);
        }
        if (bNegative)
        {
            Mapping.Modifiers.Add(NewObject<UInputModifierNegate>(InputContext));
        }
    };

    for (const FKey& Key : {EKeys::W, EKeys::Up}) { MapDirection(Key, true, false); }
    for (const FKey& Key : {EKeys::S, EKeys::Down}) { MapDirection(Key, true, true); }
    for (const FKey& Key : {EKeys::A, EKeys::Left}) { MapDirection(Key, false, true); }
    for (const FKey& Key : {EKeys::D, EKeys::Right}) { MapDirection(Key, false, false); }
    InputContext->MapKey(MoveAction, EKeys::Gamepad_Left2D);
    InputContext->MapKey(RunAction, EKeys::LeftShift);
    InputContext->MapKey(InteractAction, EKeys::E);
    InputContext->MapKey(InteractAction, EKeys::Gamepad_FaceButton_Bottom);
    GConfig->GetInt(TEXT("Cal.Controls"), TEXT("RunButton"), RunButton, GGameUserSettingsIni);
    RunButton = FMath::Clamp(RunButton, 0, 2);
    ApplyRunBinding();
    const auto BindKey = [this](TObjectPtr<UInputAction>& Action, const FKey& Key, EInputActionValueType Type = EInputActionValueType::Boolean)
    {
        Action = NewObject<UInputAction>(this);
        Action->ValueType = Type;
        InputContext->MapKey(Action, Key);
    };
    BindKey(MouseLookAction, EKeys::Mouse2D, EInputActionValueType::Axis2D);
    BindKey(StickLookAction, EKeys::Gamepad_Right2D, EInputActionValueType::Axis2D);
    BindKey(OrbitHoldAction, EKeys::RightMouseButton);
    BindKey(ZoomAction, EKeys::MouseWheelAxis, EInputActionValueType::Axis1D);
    BindKey(ResetAction, EKeys::Home);
    BindKey(SensitivityUpAction, EKeys::Equals);
    BindKey(SensitivityDownAction, EKeys::Hyphen);
    BindKey(CloseDialogueAction, EKeys::Escape);
    BindKey(LightingAction, EKeys::F6);
    BindKey(SaveAction, EKeys::F5);
    BindKey(LoadAction, EKeys::F9);
    BindKey(RunBindingAction, EKeys::F7);
    BindKey(ChoiceNextAction, EKeys::Down);
    BindKey(ChoicePreviousAction, EKeys::Up);
    InputContext->MapKey(ChoiceNextAction, EKeys::Gamepad_DPad_Down);
    InputContext->MapKey(ChoicePreviousAction, EKeys::Gamepad_DPad_Up);
    auto* DeadZone = NewObject<UInputModifierDeadZone>(InputContext);
    DeadZone->LowerThreshold = .19f;
    DeadZone->UpperThreshold = .95f;
    StickLookAction->Modifiers.Add(DeadZone);
    InputContext->MapKey(ResetAction, EKeys::MiddleMouseButton);
    InputContext->MapKey(ResetAction, EKeys::Gamepad_RightThumbstick);
    InputContext->MapKey(SensitivityUpAction, EKeys::Gamepad_DPad_Right);
    InputContext->MapKey(SensitivityDownAction, EKeys::Gamepad_DPad_Left);
    InputContext->MapKey(CloseDialogueAction, EKeys::Gamepad_FaceButton_Right);
    InputContext->MapKey(CloseDialogueAction, EKeys::Gamepad_Special_Right);
    InputContext->MapKey(InteractAction, EKeys::Enter);
}

void ACoastCharacter::PawnClientRestart()
{
    Super::PawnClientRestart();
    CreateInput();
    if (const APlayerController* Player = Cast<APlayerController>(GetController()))
    {
        if (auto* Input = ULocalPlayer::GetSubsystem<UEnhancedInputLocalPlayerSubsystem>(Player->GetLocalPlayer()))
        {
            Input->RemoveMappingContext(InputContext);
            Input->AddMappingContext(InputContext, 0);
        }
    }
}

void ACoastCharacter::UnPossessed()
{
    if (const APlayerController* Player = Cast<APlayerController>(GetController()))
    {
        if (auto* Input = ULocalPlayer::GetSubsystem<UEnhancedInputLocalPlayerSubsystem>(Player->GetLocalPlayer()))
        {
            Input->RemoveMappingContext(InputContext);
        }
    }
    CloseDialogue();
    bMouseOrbit = false;
    StopRun();
    Super::UnPossessed();
}

void ACoastCharacter::SetupPlayerInputComponent(UInputComponent* PlayerInputComponent)
{
    Super::SetupPlayerInputComponent(PlayerInputComponent);
    CreateInput();
    if (auto* Input = Cast<UEnhancedInputComponent>(PlayerInputComponent))
    {
        Input->BindAction(MoveAction, ETriggerEvent::Triggered, this, &ACoastCharacter::Move);
        Input->BindAction(RunAction, ETriggerEvent::Started, this, &ACoastCharacter::StartRun);
        Input->BindAction(RunAction, ETriggerEvent::Completed, this, &ACoastCharacter::StopRun);
        Input->BindAction(RunAction, ETriggerEvent::Canceled, this, &ACoastCharacter::StopRun);
        Input->BindAction(InteractAction, ETriggerEvent::Started, this, &ACoastCharacter::Interact);
        Input->BindAction(MouseLookAction, ETriggerEvent::Triggered, this, &ACoastCharacter::MouseOrbit);
        Input->BindAction(StickLookAction, ETriggerEvent::Triggered, this, &ACoastCharacter::StickOrbit);
        Input->BindAction(OrbitHoldAction, ETriggerEvent::Started, this, &ACoastCharacter::StartMouseOrbit);
        Input->BindAction(OrbitHoldAction, ETriggerEvent::Canceled, this, &ACoastCharacter::StopMouseOrbit);
        Input->BindAction(OrbitHoldAction, ETriggerEvent::Completed, this, &ACoastCharacter::StopMouseOrbit);
        Input->BindAction(ZoomAction, ETriggerEvent::Triggered, this, &ACoastCharacter::OrbitZoom);
        Input->BindAction(ResetAction, ETriggerEvent::Started, this, &ACoastCharacter::ResetOrbit);
        Input->BindAction(SensitivityUpAction, ETriggerEvent::Started, this, &ACoastCharacter::IncreaseSensitivity);
        Input->BindAction(SensitivityDownAction, ETriggerEvent::Started, this, &ACoastCharacter::DecreaseSensitivity);
        Input->BindAction(CloseDialogueAction, ETriggerEvent::Started, this, &ACoastCharacter::CancelInput);
        Input->BindAction(LightingAction, ETriggerEvent::Started, this, &ACoastCharacter::CycleLighting);
        Input->BindAction(ChoiceNextAction, ETriggerEvent::Started, this, &ACoastCharacter::NextChoice);
        Input->BindAction(ChoicePreviousAction, ETriggerEvent::Started, this, &ACoastCharacter::PreviousChoice);
        Input->BindAction(SaveAction, ETriggerEvent::Started, this, &ACoastCharacter::SaveFromInput);
        Input->BindAction(LoadAction, ETriggerEvent::Started, this, &ACoastCharacter::LoadFromInput);
        Input->BindAction(RunBindingAction, ETriggerEvent::Started, this, &ACoastCharacter::CycleRunBinding);
    }
}

void ACoastCharacter::Move(const FInputActionValue& Value)
{
    if (HasDialogue() || HasMenu() || TacticalTrial)
    {
        return;
    }
    FVector2D Axis = Value.Get<FVector2D>();
    if (Axis.SizeSquared() > 1.0) { Axis.Normalize(); }
    const FRotator ViewYaw(0.0, Camera->GetComponentRotation().Yaw, 0.0);
    AddMovementInput(ViewYaw.Vector(), Axis.Y);
    AddMovementInput(FRotationMatrix(ViewYaw).GetUnitAxis(EAxis::Y), Axis.X);
}

void ACoastCharacter::StartRun()
{
    bRunRequested = true;
    GetCharacterMovement()->MaxWalkSpeed = RunSpeed;
}

void ACoastCharacter::StopRun()
{
    bRunRequested = false;
    GetCharacterMovement()->MaxWalkSpeed = WalkSpeed;
}

void ACoastCharacter::Tick(float DeltaSeconds)
{
    Super::Tick(DeltaSeconds);
    UpdateOrbit(DeltaSeconds);

    const FVector Location = GetActorLocation();
    if (bVillageEnabled && !bInsideTavern && Location.Z < -270.0)
    {
        if (const AActor* Shore = FindVillageMarker(TEXT("CalTavernOutside")))
        {
            if (TeleportTo(Shore->GetActorLocation(), GetActorRotation()))
            {
                GetCharacterMovement()->StopMovementImmediately();
                bHasLastLocation = false;
                return;
            }
        }
    }
    FVector Delta = bHasLastLocation ? Location - LastLocation : FVector::ZeroVector;
    bHasLastLocation = true;
    LastLocation = Location;
    Delta.Z = 0.0;

    const float Speed = TacticalTrial ? Delta.Size2D() / FMath::Max(DeltaSeconds,.001f) : GetVelocity().Size2D();
    const bool bWalking = Speed > 10.0f && Delta.SizeSquared() > 0.0025;
    const bool bRunning = bWalking && Speed > WalkSpeed + 24.0f;
    const FRotator ViewYaw(0.0, Camera->GetComponentRotation().Yaw, 0.0);
    const APlayerController* Player = Cast<APlayerController>(GetController());
    const double FigureYaw = Player && Player->PlayerCameraManager
        ? Player->PlayerCameraManager->GetCameraRotation().Yaw : ViewYaw.Yaw;
    Figure->SetWorldRotation(FRotator(0.0, FigureYaw + 90.0, 0.0));

    if (bWalking)
    {
        TravelHeading = Delta.GetSafeNormal();
        bHasTravelHeading = true;
        FootstepTravel += Delta.Size();
        const float FootSpacing = bRunning ? 68.0f : 49.0f;
        if (FootstepTravel >= FootSpacing)
        {
            FootstepTravel = FMath::Fmod(FootstepTravel, FootSpacing);
            if (USoundBase* Sound = bInsideTavern ? WoodStep.Get() : StoneStep.Get())
            {
                UGameplayStatics::PlaySoundAtLocation(this,Sound,Location,.43f,FMath::FRandRange(.90f,1.12f));
            }
        }
        const float Stride = FMath::Max(1.0f, bRunning ? RunStrideCentimeters : WalkStrideCentimeters);
        StridePhase = FMath::Frac(StridePhase + Delta.Size2D() / Stride);
        IdleTime = 0.0f;
    }
    else
    {
        IdleTime += DeltaSeconds;
    }

    UpdateComparisonAnimation(FigureYaw,bWalking,bRunning);
    if (bHasTravelHeading)
    {
        const FVector Planar = FRotator(0,FigureYaw,0).UnrotateVector(TravelHeading);

        const bool bFacingSide = Facing == ECoastFacing::East || Facing == ECoastFacing::West;
        const double SideThreshold = bFacingSide ? .83 : 1.20;
        Facing = FMath::Abs(Planar.Y) > FMath::Abs(Planar.X) * SideThreshold
            ? (Planar.Y < 0 ? ECoastFacing::West : ECoastFacing::East)
            : (Planar.X > 0 ? ECoastFacing::North : ECoastFacing::South);
    }
    const FCoastDirectionArt* Art = DirectionArt.Find(Facing);
    if (!Art)
    {
        return;
    }

    UPaperFlipbook* Clip = bRunning && Art->Run ? Art->Run.Get()
        : (bWalking && Art->Walk ? Art->Walk.Get() : Art->Idle.Get());
    if (Figure->GetFlipbook() != Clip)
    {
        Figure->SetFlipbook(Clip);
        Figure->Stop();
    }
    if (Clip && Clip->GetTotalDuration() > 0.0f)
    {
        const float Duration = Clip->GetTotalDuration();
        const float Time = bWalking ? StridePhase * Duration : FMath::Fmod(IdleTime, Duration);
        Figure->SetPlaybackPosition(Time, false);
    }
}
