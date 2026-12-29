Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

$Base = Split-Path -Parent $MyInvocation.MyCommand.Path
$Root = Split-Path -Parent $Base
$Ctl  = Join-Path $Root "tools\os-ctl.ps1"
if (-not (Test-Path $Ctl)) { $Ctl = Join-Path $Base "tools\os-ctl.ps1" }

function Run-Ctl([string[]]$ArgsList) {
    if (-not (Test-Path $Ctl)) { return "os-ctl.ps1 not found" }
    $out = & powershell -NoProfile -ExecutionPolicy Bypass -File $Ctl @ArgsList 2>&1
    return ($out | Out-String).Trim()
}

[xml]$xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="LunarOS Command Center"
        Width="860" Height="640"
        WindowStartupLocation="CenterScreen"
        Background="#0B0F19"
        Foreground="#E6EDF7"
        FontFamily="Segoe UI"
        ResizeMode="CanMinimize">
    <Window.Resources>
        <Style TargetType="Button">
            <Setter Property="Background" Value="#182133"/>
            <Setter Property="Foreground" Value="#E6EDF7"/>
            <Setter Property="BorderBrush" Value="#26334D"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Padding" Value="14,9"/>
            <Setter Property="FontSize" Value="13"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="b" Background="{TemplateBinding Background}"
                                BorderBrush="{TemplateBinding BorderBrush}"
                                BorderThickness="{TemplateBinding BorderThickness}"
                                CornerRadius="8" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="b" Property="Background" Value="#22304A"/>
                                <Setter TargetName="b" Property="BorderBrush" Value="#6094F1"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="b" Property="Background" Value="#141C2B"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>
        <Style x:Key="AccentBtn" TargetType="Button" BasedOn="{StaticResource {x:Type Button}}">
            <Setter Property="Background" Value="#2563EB"/>
            <Setter Property="BorderBrush" Value="#6094F1"/>
        </Style>
    </Window.Resources>

    <Grid Margin="22">
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>

        <!-- Header -->
        <Grid Grid.Row="0" Margin="0,0,0,16">
            <StackPanel>
                <TextBlock Text="LunarOS" FontSize="24" FontWeight="Bold" Foreground="#FFFFFF"/>
                <TextBlock Text="v1.2.0  |  lightweight desktop &amp; performance control" FontSize="12" Foreground="#8B9BB8" Margin="0,2,0,0"/>
            </StackPanel>
            <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
                <Button x:Name="BtnUpdate" Content="Check Updates" Margin="0,0,8,0"/>
                <Button x:Name="BtnRefresh" Content="Refresh" Style="{StaticResource AccentBtn}"/>
            </StackPanel>
        </Grid>

        <!-- Live Stats Row -->
        <UniformGrid Grid.Row="1" Columns="4" Margin="0,0,0,16">
            <Border Background="#121826" BorderBrush="#1F2A40" BorderThickness="1" CornerRadius="10" Padding="14" Margin="0,0,8,0">
                <StackPanel>
                    <TextBlock Text="CPU" FontSize="11" Foreground="#8B9BB8"/>
                    <TextBlock x:Name="TxtCpu" Text="--%" FontSize="22" FontWeight="Bold" Margin="0,2,0,0"/>
                </StackPanel>
            </Border>
            <Border Background="#121826" BorderBrush="#1F2A40" BorderThickness="1" CornerRadius="10" Padding="14" Margin="4,0,4,0">
                <StackPanel>
                    <TextBlock Text="RAM USED" FontSize="11" Foreground="#8B9BB8"/>
                    <TextBlock x:Name="TxtRam" Text="-- / -- GB" FontSize="19" FontWeight="Bold" Margin="0,4,0,0"/>
                </StackPanel>
            </Border>
            <Border Background="#121826" BorderBrush="#1F2A40" BorderThickness="1" CornerRadius="10" Padding="14" Margin="4,0,4,0">
                <StackPanel>
                    <TextBlock Text="C:\ FREE" FontSize="11" Foreground="#8B9BB8"/>
                    <TextBlock x:Name="TxtDisk" Text="-- GB" FontSize="22" FontWeight="Bold" Margin="0,2,0,0"/>
                </StackPanel>
            </Border>
            <Border Background="#121826" BorderBrush="#1F2A40" BorderThickness="1" CornerRadius="10" Padding="14" Margin="8,0,0,0">
                <StackPanel>
                    <TextBlock Text="SMOOTH" FontSize="11" Foreground="#8B9BB8"/>
                    <TextBlock x:Name="TxtSmooth" Text="-- MB" FontSize="22" FontWeight="Bold" Foreground="#6094F1" Margin="0,2,0,0"/>
                </StackPanel>
            </Border>
        </UniformGrid>

        <!-- Main Cards -->
        <Grid Grid.Row="2">
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="*"/>
            </Grid.ColumnDefinitions>

            <!-- Left Column: Profiles & Appearance -->
            <StackPanel Grid.Column="0" Margin="0,0,8,0">
                <Border Background="#121826" BorderBrush="#1F2A40" BorderThickness="1" CornerRadius="10" Padding="16" Margin="0,0,0,12">
                    <StackPanel>
                        <TextBlock Text="Game Mode" FontSize="14" FontWeight="SemiBold" Margin="0,0,0,8"/>
                        <TextBlock Text="Pause Wallpaper Engine and switch power plan for games." FontSize="12" Foreground="#8B9BB8" Margin="0,0,0,10"/>
                        <UniformGrid Columns="2">
                            <Button x:Name="BtnGameOn" Content="Game Mode ON" Style="{StaticResource AccentBtn}" Margin="0,0,4,0"/>
                            <Button x:Name="BtnGameOff" Content="Game Mode OFF" Margin="4,0,0,0"/>
                        </UniformGrid>
                    </StackPanel>
                </Border>

                <Border Background="#121826" BorderBrush="#1F2A40" BorderThickness="1" CornerRadius="10" Padding="16">
                    <StackPanel>
                        <TextBlock Text="Glass &amp; Accent" FontSize="14" FontWeight="SemiBold" Margin="0,0,0,10"/>
                        <TextBlock x:Name="TxtTint" Text="Glass Tint: 0.30" FontSize="12" Foreground="#8B9BB8"/>
                        <Slider x:Name="SldTint" Minimum="0.30" Maximum="0.95" Value="0.30" TickFrequency="0.05" IsSnapToTickEnabled="True" Margin="0,6,0,10"/>
                        <UniformGrid Columns="3" Margin="0,0,0,10">
                            <Button x:Name="BtnRelaxed" Content="Relaxed" Margin="0,0,3,0"/>
                            <Button x:Name="BtnNormal" Content="Normal" Margin="2,0,2,0"/>
                            <Button x:Name="BtnSnappy" Content="Snappy" Margin="3,0,0,0"/>
                        </UniformGrid>
                        <Button x:Name="BtnSyncColor" Content="Sync Accent from Wallpaper Engine"/>
                    </StackPanel>
                </Border>
            </StackPanel>

            <!-- Right Column: Quick Tools & Cleanup -->
            <StackPanel Grid.Column="1" Margin="8,0,0,0">
                <Border Background="#121826" BorderBrush="#1F2A40" BorderThickness="1" CornerRadius="10" Padding="16" Margin="0,0,0,12">
                    <StackPanel>
                        <TextBlock Text="Cleanup &amp; Performance" FontSize="14" FontWeight="SemiBold" Margin="0,0,0,10"/>
                        <UniformGrid Columns="2" Margin="0,0,0,8">
                            <Button x:Name="BtnClean" Content="Clean Temp &amp; Logs" Margin="0,0,4,0"/>
                            <Button x:Name="BtnBench" Content="Save Benchmark" Margin="4,0,0,0"/>
                        </UniformGrid>
                        <UniformGrid Columns="2">
                            <Button x:Name="BtnAnimFast" Content="Instant Menus (0ms)" Margin="0,0,4,0"/>
                            <Button x:Name="BtnStartup" Content="Startup Audit" Margin="4,0,0,0"/>
                        </UniformGrid>
                    </StackPanel>
                </Border>

                <Border Background="#121826" BorderBrush="#1F2A40" BorderThickness="1" CornerRadius="10" Padding="16">
                    <StackPanel>
                        <TextBlock Text="Quick Launch" FontSize="14" FontWeight="SemiBold" Margin="0,0,0,10"/>
                        <UniformGrid Columns="2" Margin="0,0,0,8">
                            <Button x:Name="BtnRestartSmooth" Content="Restart Smooth" Margin="0,0,4,0"/>
                            <Button x:Name="BtnArgus" Content="Argus Task Mgr" Margin="4,0,0,0"/>
                        </UniformGrid>
                        <UniformGrid Columns="2">
                            <Button x:Name="BtnEverything" Content="Everything Search" Margin="0,0,4,0"/>
                            <Button x:Name="BtnWindhawk" Content="Windhawk" Margin="4,0,0,0"/>
                        </UniformGrid>
                    </StackPanel>
                </Border>
            </StackPanel>
        </Grid>

        <!-- Output Log Bar -->
        <Border Grid.Row="3" Background="#0E131F" BorderBrush="#1F2A40" BorderThickness="1" CornerRadius="8" Padding="10,8" Margin="0,14,0,0">
            <TextBlock x:Name="TxtLog" Text="Ready." FontFamily="Cascadia Mono" FontSize="11.5" Foreground="#9FB2D1" TextWrapping="Wrap"/>
        </Border>
    </Grid>
</Window>
"@

$reader = New-Object System.Xml.XmlNodeReader $xaml
$win = [Windows.Markup.XamlReader]::Load($reader)

$find = { param($n) $win.FindName($n) }
$TxtCpu = & $find "TxtCpu"
$TxtRam = & $find "TxtRam"
$TxtDisk = & $find "TxtDisk"
$TxtSmooth = & $find "TxtSmooth"
$TxtLog = & $find "TxtLog"
$TxtTint = & $find "TxtTint"
$SldTint = & $find "SldTint"

function Update-Stats {
    try {
        $os = Get-CimInstance Win32_OperatingSystem
        $used = [Math]::Round(($os.TotalVisibleMemorySize - $os.FreePhysicalMemory) / 1MB, 1)
        $tot = [Math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
        $cpu = (Get-CimInstance Win32_Processor | Measure-Object LoadPercentage -Average).Average
        $free = [Math]::Round((Get-PSDrive C).Free / 1GB, 1)
        $sm = [Math]::Round(((Get-Process -Name "smooth" -ErrorAction SilentlyContinue | Measure-Object WorkingSet64 -Sum).Sum / 1MB), 1)
        $TxtCpu.Text = "$cpu%"
        $TxtRam.Text = "$used / $tot GB"
        $TxtDisk.Text = "$free GB"
        $TxtSmooth.Text = "$sm MB"
    } catch {}
}

$SldTint.Add_ValueChanged({
    $v = [Math]::Round($SldTint.Value, 2)
    $TxtTint.Text = "Glass Tint: $v"
})

(& $find "BtnRefresh").Add_Click({ Update-Stats; $TxtLog.Text = "Refreshed stats." })
(& $find "BtnUpdate").Add_Click({ $TxtLog.Text = Run-Ctl @("-Action", "update") })
(& $find "BtnGameOn").Add_Click({ $TxtLog.Text = Run-Ctl @("-Action", "game-on"); Update-Stats })
(& $find "BtnGameOff").Add_Click({ $TxtLog.Text = Run-Ctl @("-Action", "game-off"); Update-Stats })
(& $find "BtnSyncColor").Add_Click({ $TxtLog.Text = Run-Ctl @("-Action", "sync-color") })
(& $find "BtnClean").Add_Click({ $TxtLog.Text = Run-Ctl @("-Action", "clean"); Update-Stats })
(& $find "BtnBench").Add_Click({ $TxtLog.Text = Run-Ctl @("-Action", "benchmark") })
(& $find "BtnAnimFast").Add_Click({ $TxtLog.Text = Run-Ctl @("-Action", "anim-fast") })
(& $find "BtnStartup").Add_Click({ $TxtLog.Text = Run-Ctl @("-Action", "startup-audit") })
(& $find "BtnRestartSmooth").Add_Click({ $TxtLog.Text = Run-Ctl @("-Action", "restart-smooth"); Update-Stats })
(& $find "BtnArgus").Add_Click({ $null = Run-Ctl @("-Action", "argus"); $TxtLog.Text = "Opened Argus Task Manager." })
(& $find "BtnEverything").Add_Click({
    if (Test-Path "C:\Program Files\Everything\Everything.exe") { Start-Process "C:\Program Files\Everything\Everything.exe"; $TxtLog.Text = "Opened Everything." }
    else { $TxtLog.Text = "Everything is not installed." }
})
(& $find "BtnWindhawk").Add_Click({
    if (Test-Path "C:\Program Files\Windhawk\windhawk.exe") { Start-Process "C:\Program Files\Windhawk\windhawk.exe"; $TxtLog.Text = "Opened Windhawk." }
    else { $TxtLog.Text = "Windhawk is not installed." }
})

(& $find "BtnRelaxed").Add_Click({
    $v = [Math]::Round($SldTint.Value, 2)
    $TxtLog.Text = Run-Ctl @("-Action", "smooth-style", "-Tint", "$v", "-Speed", "relaxed")
})
(& $find "BtnNormal").Add_Click({
    $v = [Math]::Round($SldTint.Value, 2)
    $TxtLog.Text = Run-Ctl @("-Action", "smooth-style", "-Tint", "$v", "-Speed", "normal")
})
(& $find "BtnSnappy").Add_Click({
    $v = [Math]::Round($SldTint.Value, 2)
    $TxtLog.Text = Run-Ctl @("-Action", "smooth-style", "-Tint", "$v", "-Speed", "snappy")
})

Update-Stats
$null = $win.ShowDialog()
