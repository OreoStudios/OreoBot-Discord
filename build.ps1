# Builds bot.bin, the program for Linux servers, in this directory. Needs Docker.
docker build --target file -o . -f owlang/Dockerfile .
Write-Host "Exit code: $LASTEXITCODE"
