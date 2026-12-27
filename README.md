# PoE2 Companion (Fase 1)

## Requisitos (Windows)
Git, .NET 10 SDK, Flutter Stable, Visual Studio com "Desenvolvimento para desktop com C++"
(exigido pelo Flutter Windows; o VS Code não basta) e Docker Desktop aberto.
Confira com `flutter doctor`.

## Instalação
    powershell -ExecutionPolicy Bypass -File .\setup.ps1   # cria o .env
    notepad .env                                           # senha (sem ; ) e seu contato
    powershell -ExecutionPolicy Bypass -File .\setup.ps1   # compila, testa, sobe o banco

## Execução (um terminal para cada)
    powershell -ExecutionPolicy Bypass -File .\run.ps1 worker   # aplica a migration e coleta por hora
    powershell -ExecutionPolicy Bypass -File .\run.ps1 api
    powershell -ExecutionPolicy Bypass -File .\run.ps1 app

Teste: http://localhost:5080/health e http://localhost:5080/api/leagues

A senha do PostgreSQL é gravada na criação do volume; mudá-la depois no .env não altera o banco.
