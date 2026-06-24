$ErrorActionPreference = "Continue"
$allPassed = $true

Write-Host ""
Write-Host "========================================"
Write-Host "   City Memory Project Env Check"
Write-Host "========================================"
Write-Host ""

# 1. Check Java 17
Write-Host "[1/6] Checking Java 17..."

try {
    $javaOutput = java -version 2>&1 | Select-Object -First 1
    if ($LASTEXITCODE -eq 0 -or $javaOutput) {
        Write-Host "  [OK] Java installed: $javaOutput" -ForegroundColor Green

        if ($javaOutput -match "17\.") {
            Write-Host "  [OK] Java 17 version OK" -ForegroundColor Green
        } else {
            Write-Host "  [WARN] Version may not be 17" -ForegroundColor Yellow
        }
    }
} catch {
    Write-Host "  [FAIL] Java not found" -ForegroundColor Red
    Write-Host "  Install: https://adoptium.net/temurin/releases/?version=17" -ForegroundColor Cyan
    Write-Host "  Set JAVA_HOME and add %JAVA_HOME%\bin to PATH" -ForegroundColor Cyan
    $allPassed = $false
}

# 2. Check Maven
Write-Host ""
Write-Host "[2/6] Checking Maven..."

try {
    $mvnOutput = mvn -version 2>&1 | Select-Object -First 1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "  [OK] Maven: $mvnOutput" -ForegroundColor Green
    }
} catch {
    Write-Host "  [FAIL] Maven not found" -ForegroundColor Red
    Write-Host "  Install: https://maven.apache.org/download.cgi" -ForegroundColor Cyan
    Write-Host "  Set MAVEN_HOME and add %MAVEN_HOME%\bin to PATH" -ForegroundColor Cyan
    $allPassed = $false
}

# 3. Check MySQL
Write-Host ""
Write-Host "[3/6] Checking MySQL..."

$mysqlSvc = Get-Service -Name "MySQL*" -ErrorAction SilentlyContinue
if ($mysqlSvc) {
    if ($mysqlSvc.Status -eq "Running") {
        Write-Host "  [OK] MySQL service running: $($mysqlSvc.DisplayName)" -ForegroundColor Green
        try {
            $mysqlVer = & mysql --version 2>&1
            if ($LASTEXITCODE -eq 0) {
                Write-Host "  [OK] $mysqlVer" -ForegroundColor Green
            }
        } catch {}
    } else {
        Write-Host "  [WARN] MySQL service not running" -ForegroundColor Yellow
        Write-Host "  Run: Start-Service MySQL" -ForegroundColor Cyan
    }
} else {
    Write-Host "  [FAIL] MySQL not installed" -ForegroundColor Red
    Write-Host "  Install: https://dev.mysql.com/downloads/mysql/" -ForegroundColor Cyan
    Write-Host "  Download MySQL 8.0, use MySQL Installer" -ForegroundColor Cyan
    $allPassed = $false
}

# 4. Check Redis
Write-Host ""
Write-Host "[4/6] Checking Redis..."

$redisSvc = Get-Service -Name "Redis*" -ErrorAction SilentlyContinue
if ($redisSvc) {
    if ($redisSvc.Status -eq "Running") {
        Write-Host "  [OK] Redis service running: $($redisSvc.DisplayName)" -ForegroundColor Green
    } else {
        Write-Host "  [WARN] Redis service not running" -ForegroundColor Yellow
        Write-Host "  Run: Start-Service Redis" -ForegroundColor Cyan
    }
} else {
    Write-Host "  [FAIL] Redis not installed" -ForegroundColor Red
    Write-Host "  Install with winget:" -ForegroundColor Cyan
    Write-Host "    winget install MemcachedIO.Redis" -ForegroundColor White
    Write-Host "  Or: https://github.com/microsoftarchive/redis/releases" -ForegroundColor Cyan
    Write-Host "  Then register service:" -ForegroundColor Cyan
    Write-Host "    redis-server --service-install" -ForegroundColor White
    Write-Host "    redis-server --service-start" -ForegroundColor White
    $allPassed = $false
}

# 5. Check Flutter
Write-Host ""
Write-Host "[5/6] Checking Flutter..."

try {
    $flutterVer = & flutter --version 2>&1 | Select-Object -First 1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "  [OK] Flutter installed: $flutterVer" -ForegroundColor Green
        Write-Host ""
        Write-Host "  Running flutter doctor:" -ForegroundColor Cyan
        & flutter doctor
    }
} catch {
    Write-Host "  [FAIL] Flutter not found" -ForegroundColor Red
    Write-Host "  Install: https://docs.flutter.dev/get-started/install/windows" -ForegroundColor Cyan
    Write-Host "  Add flutter\bin to PATH" -ForegroundColor Cyan
    $allPassed = $false
}

# 6. Project Structure
Write-Host ""
Write-Host "[6/6] Checking project structure..."

if (Test-Path "backend") {
    Write-Host "  [OK] backend/ exists" -ForegroundColor Green
} else {
    Write-Host "  [INFO] backend/ not found (create it)" -ForegroundColor Yellow
}

if (Test-Path "frontend") {
    Write-Host "  [OK] frontend/ exists" -ForegroundColor Green
} else {
    Write-Host "  [INFO] frontend/ not found (create it)" -ForegroundColor Yellow
}

# Summary
Write-Host ""
Write-Host "========================================"
if ($allPassed) {
    Write-Host "   [SUCCESS] All checks passed!" -ForegroundColor Green
} else {
    Write-Host "   [WARN] Some items need attention" -ForegroundColor Yellow
}
Write-Host "========================================"
Write-Host ""
