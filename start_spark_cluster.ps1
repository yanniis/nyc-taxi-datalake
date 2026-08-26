# Demarre un cluster Spark standalone local (1 master + 1 worker) sur cette machine,
# utilise par le notebook (SparkSession.master("spark://127.0.0.1:7077")).
# Master et worker tournent sur l'hote (pas en conteneur) car le pipeline lit/ecrit
# directement sur le systeme de fichiers local (C:\Master2\DataLake\_silver, _gold, ...).

$ErrorActionPreference = "Stop"

# memes variables Hadoop/winutils que le notebook (cellule d'environnement) --
# sans elles, les executeurs (JVM du worker) plantent en ecriture parquet avec
# UnsatisfiedLinkError: NativeIO$Windows.createDirectoryWithMode0
$env:HADOOP_HOME = "C:\hadoop\current"
$env:PATH = "C:\hadoop\current\bin;" + $env:PATH
$env:_JAVA_OPTIONS = "-Djava.library.path=C:\hadoop\current\bin"

$SparkHome = python -c "import pyspark, os; print(os.path.dirname(pyspark.__file__))"
$env:SPARK_HOME = $SparkHome
$SparkClass = Join-Path $SparkHome "bin\spark-class.cmd"

function Test-PortOpen($port) {
    (Test-NetConnection -ComputerName 127.0.0.1 -Port $port -WarningAction SilentlyContinue).TcpTestSucceeded
}

if (Test-PortOpen 7077) {
    Write-Host "Spark master deja demarre sur 127.0.0.1:7077"
} else {
    Write-Host "Demarrage du master Spark (spark://127.0.0.1:7077, UI http://127.0.0.1:8080)..."
    Start-Process -FilePath $SparkClass `
        -ArgumentList "org.apache.spark.deploy.master.Master --host 127.0.0.1 --port 7077 --webui-port 8080" `
        -WindowStyle Hidden `
        -RedirectStandardOutput "$PSScriptRoot\spark-master.log" `
        -RedirectStandardError "$PSScriptRoot\spark-master.err.log"
    Start-Sleep -Seconds 5
}

if (Test-PortOpen 8081) {
    Write-Host "Spark worker deja demarre (UI http://127.0.0.1:8081)"
} else {
    Write-Host "Demarrage du worker Spark (4 coeurs, 6g RAM, UI http://127.0.0.1:8081)..."
    Start-Process -FilePath $SparkClass `
        -ArgumentList "org.apache.spark.deploy.worker.Worker spark://127.0.0.1:7077 --webui-port 8081 --cores 4 --memory 6g" `
        -WindowStyle Hidden `
        -RedirectStandardOutput "$PSScriptRoot\spark-worker.log" `
        -RedirectStandardError "$PSScriptRoot\spark-worker.err.log"
    Start-Sleep -Seconds 5
}

Write-Host "Pret. Master UI : http://127.0.0.1:8080  |  Worker UI : http://127.0.0.1:8081"
