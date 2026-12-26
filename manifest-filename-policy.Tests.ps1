BeforeAll {
    $script:validatorPath = Join-Path $PSScriptRoot '.github/scripts/validate-manifest-filenames.ps1'
}

Describe 'Scoop manifest filename policy' {
    It 'accepts lowercase manifest filenames' {
        $bucket = Join-Path $TestDrive 'lowercase-bucket'
        New-Item -ItemType Directory -Path $bucket -Force | Out-Null
        [System.IO.File]::WriteAllText((Join-Path $bucket 'example-manifest.json'), '{}')

        { & $script:validatorPath -BucketPath $bucket } | Should -Not -Throw
    }

    It 'rejects uppercase letters in the manifest filename, including the extension' {
        $bucket = Join-Path $TestDrive 'uppercase-bucket'
        New-Item -ItemType Directory -Path $bucket -Force | Out-Null
        [System.IO.File]::WriteAllText((Join-Path $bucket 'WinMend.JSON'), '{}')

        { & $script:validatorPath -BucketPath $bucket } | Should -Throw '*Manifest filename policy failed*'
    }

    It 'accepts all manifest filenames currently in this bucket' {
        $bucket = Join-Path $PSScriptRoot 'bucket'

        { & $script:validatorPath -BucketPath $bucket } | Should -Not -Throw
    }
}
