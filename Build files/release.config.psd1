@{
    GameTitle        = 'Pokemon Tectonic'
    DriveFolderId    = '1ZkpLqyPlt8fqeff9kqFWYBcIpzwESE8_'
    DeployCableClub  = $true
    VersionPinRepo   = 'Pokemon-Tectonic-Team/tectonic-data'
    VersionPinFile   = 'src/loadTectonicRepoData.ts'
    # tectonic-tools' deploy reads tectonic-data's build output.
    WebsiteWorkflows = @(
        @{ Repo = 'Pokemon-Tectonic-Team/tectonic-data'; Workflow = 'build-public.yml' },
        @{ Repo = 'Pokemon-Tectonic-Team/tectonic-tools'; Workflow = 'deploy.yml' }
    )
}