#include "CoastCharacter.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "GameFramework/PlayerController.h"
#include "Kismet/GameplayStatics.h"

void ACoastCharacter::SetMenuCursorVisible()
{
    if (APlayerController* Player = Cast<APlayerController>(GetController()))
    {
        Player->bShowMouseCursor = HasMenu() || !Choices.IsEmpty();
        Player->bEnableClickEvents = Player->bShowMouseCursor;
    }
}

FText ACoastCharacter::GetNotice() const
{
    return GetWorld()->GetTimeSeconds() < FlavorUntil ? FlavorText : FText::GetEmpty();
}

FText ACoastCharacter::GetJournalSummary() const
{
    if (Menu != EMenu::Journal) { return {}; }
    const FText Entry = Progress.Journal.Contains(TEXT("TrilhaMarcada")) ? NSLOCTEXT("CalMenu","Trail","A marca está perto do poste partido. Ivo vai deixar um recado em casa.")
        : Progress.Journal.Contains(TEXT("MarcoRaspado")) ? NSLOCTEXT("CalMenu","Mark","Elias ainda lembra da marca que tiraram da pedra.")
        : Progress.Journal.Contains(TEXT("RelatoDoMar")) ? NSLOCTEXT("CalMenu","Sea","Amaro contou que pediam licença ao mar para lançar as redes.")
        : NSLOCTEXT("CalMenu","NoEntry","A conversa com Ivo é o primeiro registro da jornada.");
    return FText::Format(NSLOCTEXT("CalMenu","JournalInfo","Nível {0}   PV {1}   PE {2}   Tônico ×{3} · Espada de ferro. {4}"),
        FText::AsNumber(Progress.Level),FText::AsNumber(Progress.Health),FText::AsNumber(Progress.Spirit),
        FText::AsNumber(Progress.Inventory.FindRef(TEXT("Tonico"))),Entry);
}

void ACoastCharacter::OpenTitle()
{
    Menu = EMenu::Title;
    MenuIndex = 0;
    SetMenuCursorVisible();
}

void ACoastCharacter::CancelInput()
{
    if (TacticalTrial) { return; }
    if (HasDialogue()) { CloseDialogue(); return; }
    if (!bVillageEnabled || Menu == EMenu::Title) { return; }
    if (Menu == EMenu::Journal || Menu == EMenu::Settings) { Menu = ReturnMenu; }
    else { Menu = HasMenu() ? EMenu::None : EMenu::Pause; }
    MenuIndex = 0;
    GetCharacterMovement()->StopMovementImmediately();
    SetMenuCursorVisible();
}

FText ACoastCharacter::GetMenuTitle() const
{
    switch (Menu)
    {
    case EMenu::Title: return NSLOCTEXT("CalMenu","Title","O Filho de Paimon");
    case EMenu::Pause: return NSLOCTEXT("CalMenu","Paused","Pausa");
    case EMenu::Settings: return NSLOCTEXT("CalMenu","Settings","Configurações");
    case EMenu::Journal: return NSLOCTEXT("CalMenu","Journal","Diário de Rávio");
    default: return {};
    }
}

TArray<FText> ACoastCharacter::GetMenuItems() const
{
    switch (Menu)
    {
    case EMenu::Title:
        return {NSLOCTEXT("CalMenu","NewGame","Novo jogo"), NSLOCTEXT("CalMenu","Continue","Continuar"),
            NSLOCTEXT("CalMenu","Settings","Configurações"), NSLOCTEXT("CalMenu","Quit","Sair")};
    case EMenu::Pause:
        return {NSLOCTEXT("CalMenu","Resume","Retomar"), NSLOCTEXT("CalMenu","Save","Salvar"),
            NSLOCTEXT("CalMenu","Load","Carregar"), NSLOCTEXT("CalMenu","Journal","Diário e inventário"),
            NSLOCTEXT("CalMenu","Settings","Configurações"), NSLOCTEXT("CalMenu","Quit","Sair")};
    case EMenu::Settings:
    {
        const TCHAR* Buttons[] = {TEXT("LB"), TEXT("L3"), TEXT("X")};
        return {FText::Format(NSLOCTEXT("CalMenu","RunOption","Corrida no controle · {0}"), FText::FromString(Buttons[RunButton])),
            FText::Format(NSLOCTEXT("CalMenu","SensitivityOption","Sensibilidade da câmera · {0}%"), FText::AsNumber(FMath::RoundToInt(OrbitSensitivity * 100))),
            NSLOCTEXT("CalMenu","Light","Alternar luz da aldeia"), NSLOCTEXT("CalMenu","Back","Voltar")};
    }
    case EMenu::Journal:
        return {NSLOCTEXT("CalMenu","Back","Voltar")};
    default: return {};
    }
}

void ACoastCharacter::ChangeMenuCursor(int32 Delta)
{
    const int32 Count = GetMenuItems().Num();
    if (Count > 0) { MenuIndex = (MenuIndex + Delta + Count) % Count; }
}

void ACoastCharacter::ActivateMenuItem(int32 Index)
{
    if (!GetMenuItems().IsValidIndex(Index)) { return; }
    MenuIndex = Index;
    switch (Menu)
    {
    case EMenu::Title:
        if (Index == 0 || (Index == 1 && LoadProgress())) { Menu = EMenu::None; }
        else if (Index == 2) { ReturnMenu = Menu; Menu = EMenu::Settings; }
        else if (Index == 3) { if (APlayerController* Player = Cast<APlayerController>(GetController())) { Player->ConsoleCommand(TEXT("quit")); } }
        break;
    case EMenu::Pause:
        if (Index == 0 || (Index == 1 && SaveProgress()) || (Index == 2 && LoadProgress())) { Menu = EMenu::None; }
        else if (Index == 3 || Index == 4) { ReturnMenu = Menu; Menu = Index == 3 ? EMenu::Journal : EMenu::Settings; }
        else if (Index == 5) { if (APlayerController* Player = Cast<APlayerController>(GetController())) { Player->ConsoleCommand(TEXT("quit")); } }
        break;
    case EMenu::Settings:
        if (Index == 0) { CycleRunBinding(); }
        else if (Index == 1) { ChangeSensitivity(OrbitSensitivity > 2.3f ? -1.95f : .15f); }
        else if (Index == 2) { CycleLighting(); }
        else { Menu = ReturnMenu; }
        break;
    case EMenu::Journal:
        Menu = ReturnMenu;
        break;
    default: break;
    }
    if (Menu != EMenu::Settings) { MenuIndex = 0; }
    SetMenuCursorVisible();
}
