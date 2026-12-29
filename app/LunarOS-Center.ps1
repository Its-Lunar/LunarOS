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
        Title="LunarOS"
        Width="960" Height="620"
        WindowStartupLocation="CenterScreen"
        WindowStyle="None"
        AllowsTransparency="True"
        Background="Transparent"
        FontFamily="Segoe UI"
        ResizeMode="NoResize">

    <Window.Resources>
        <!-- Minimal Nav Button -->
        <Style x:Key="NavBtn" TargetType="RadioButton">
            <Setter Property="Foreground" Value="#8A98B2"/>
            <Setter Property="FontSize" Value="13"/>
            <Setter Property="FontWeight" Value="Medium"/>
            <Setter Property="Padding" Value="12,10"/>
            <Setter Property="Margin" Value="0,0,0,4"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="RadioButton">
                        <Border x:Name="bg" Background="Transparent" CornerRadius="8" Padding="{TemplateBinding Padding}">
                            <ContentPresenter VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bg" Property="Background" Value="#141C2B"/>
                                <Setter Property="Foreground" Value="#D6E0F2"/>
                            </Trigger>
                            <Trigger Property="IsChecked" Value="True">
                                <Setter TargetName="bg" Property="Background" Value="#1B263B"/>
                                <Setter Property="Foreground" Value="#FFFFFF"/>
                                <Setter Property="FontWeight" Value="SemiBold"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Clean Surface Action Button -->
        <Style x:Key="CardBtn" TargetType="Button">
            <Setter Property="Background" Value="#182032"/>
            <Setter Property="Foreground" Value="#E6EDF7"/>
            <Setter Property="BorderBrush" Value="#253149"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Padding" Value="14,10"/>
            <Setter Property="FontSize" Value="12.5"/>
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
                                <Setter TargetName="b" Property="Background" Value="#222E46"/>
                                <Setter TargetName="b" Property="BorderBrush" Value="#6094F1"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="b" Property="Background" Value="#121826"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Primary Accent Button -->
        <Style x:Key="PrimaryBtn" TargetType="Button" BasedOn="{StaticResource CardBtn}">
            <Setter Property="Background" Value="#2563EB"/>
            <Setter Property="BorderBrush" Value="#6094F1"/>
            <Setter Property="Foreground" Value="#FFFFFF"/>
        </Style>

        <!-- Subtle Window Control Button -->
        <Style x:Key="WinBtn" TargetType="Button">
            <Setter Property="Background" Value="Transparent"/>
            <Setter Property="Foreground" Value="#8A98B2"/>
            <Setter Property="Width" Value="34"/>
            <Setter Property="Height" Value="28"/>
            <Setter Property="FontSize" Value="12"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="b" Background="{TemplateBinding Background}" CornerRadius="6">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="b" Property="Background" Value="#1F293D"/>
                                <Setter Property="Foreground" Value="#FFFFFF"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Minimal ProgressBar -->
        <Style x:Key="SlimBar" TargetType="ProgressBar">
            <Setter Property="Height" Value="5"/>
            <Setter Property="Background" Value="#1D2638"/>
            <Setter Property="Foreground" Value="#6094F1"/>
            <Setter Property="BorderThickness" Value="0"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ProgressBar">
                        <Grid>
                            <Border Background="{TemplateBinding Background}" CornerRadius="2.5"/>
                            <Border x:Name="PART_Track"/>
                            <Border x:Name="PART_Indicator" HorizontalAlignment="Left" Background="{TemplateBinding Foreground}" CornerRadius="2.5"/>
                        </Grid>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>
    </Window.Resources>

    <!-- Outer Shell with subtle glass rim and soft elevation shadow -->
    <Border Margin="14" CornerRadius="14" Background="#0A0D14" BorderBrush="#263248" BorderThickness="1">
        <Border.Effect>
            <DropShadowEffect BlurRadius="28" ShadowDepth="8" Opacity="0.65" Color="#000000"/>
        </Border.Effect>

        <Grid>
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="210"/>
                <ColumnDefinition Width="*"/>
            </Grid.ColumnDefinitions>

            <!-- Left Sidebar -->
            <Border Grid.Column="0" Background="#0D121D" CornerRadius="14,0,0,14" BorderBrush="#1A2233" BorderThickness="0,0,1,0">
                <Grid Margin="14,16,14,14">
                    <Grid.RowDefinitions>
                        <RowDefinition Height="Auto"/>
                        <RowDefinition Height="*"/>
                        <RowDefinition Height="Auto"/>
                    </Grid.RowDefinitions>

                    <!-- Brand -->
                    <StackPanel x:Name="DragBrand" Grid.Row="0" Margin="6,4,6,22" Background="Transparent">
                        <StackPanel Orientation="Horizontal">
                            <Border Width="26" Height="26" CornerRadius="8" Background="#2563EB" Margin="0,0,10,0">
                                <TextBlock Text="L" FontSize="14" FontWeight="Bold" Foreground="#FFFFFF" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                            </Border>
                            <StackPanel VerticalAlignment="Center">
                                <TextBlock Text="LunarOS" FontSize="15" FontWeight="Bold" Foreground="#FFFFFF"/>
                                <TextBlock Text="v1.2.0" FontSize="10.5" Foreground="#6094F1"/>
                            </StackPanel>
                        </StackPanel>
                    </StackPanel>

                    <!-- Navigation -->
                    <StackPanel Grid.Row="1">
                        <RadioButton x:Name="NavOverview" Content="Overview" Style="{StaticResource NavBtn}" IsChecked="True"/>
                        <RadioButton x:Name="NavAppearance" Content="Appearance" Style="{StaticResource NavBtn}"/>
                        <RadioButton x:Name="NavPerformance" Content="Performance" Style="{StaticResource NavBtn}"/>
                        <RadioButton x:Name="NavApps" Content="Apps &amp; Tools" Style="{StaticResource NavBtn}"/>
                    </StackPanel>

                    <!-- Sidebar Footer -->
                    <Border Grid.Row="2" Background="#111827" BorderBrush="#1E293B" BorderThickness="1" CornerRadius="10" Padding="10">
                        <StackPanel>
                            <TextBlock x:Name="TxtSideGpu" Text="GPU Ready" FontSize="11" Foreground="#9FB2D1" TextTrimming="CharacterEllipsis"/>
                            <TextBlock x:Name="TxtSideStack" Text="Smooth · Argus · Files" FontSize="10.5" Foreground="#5B6B88" Margin="0,2,0,0"/>
                        </StackPanel>
                    </Border>
                </Grid>
            </Border>

            <!-- Right Content Area -->
            <Grid Grid.Column="1">
                <Grid.RowDefinitions>
                    <RowDefinition Height="46"/>
                    <RowDefinition Height="*"/>
                    <RowDefinition Height="42"/>
                </Grid.RowDefinitions>

                <!-- Custom Draggable Title Bar -->
                <Grid x:Name="TitleBar" Grid.Row="0" Background="Transparent" Margin="24,0,12,0">
                    <TextBlock x:Name="TxtPageTitle" Text="Overview" FontSize="14" FontWeight="SemiBold" Foreground="#DCE6F5" VerticalAlignment="Center"/>
                    <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
                        <Button x:Name="BtnUpdate" Content="Check updates" Style="{StaticResource CardBtn}" Padding="10,5" FontSize="11.5" Margin="0,0,8,0"/>
                        <Button x:Name="BtnMin" Content="&#x2013;" Style="{StaticResource WinBtn}"/>
                        <Button x:Name="BtnClose" Content="&#x2715;" Style="{StaticResource WinBtn}"/>
                    </StackPanel>
                </Grid>

                <!-- Page: Overview -->
                <Grid x:Name="PageOverview" Grid.Row="1" Margin="24,8,24,12">
                    <StackPanel>
                        <TextBlock Text="System snapshot" FontSize="12" Foreground="#7A8AA6" Margin="0,0,0,12"/>

                        <UniformGrid Columns="4" Margin="0,0,0,18">
                            <Border Background="#111622" BorderBrush="#1D2638" BorderThickness="1" CornerRadius="10" Padding="14" Margin="0,0,6,0">
                                <StackPanel>
                                    <TextBlock Text="CPU" FontSize="10.5" Foreground="#7A8AA6"/>
                                    <TextBlock x:Name="TxtCpu" Text="--%" FontSize="24" FontWeight="Bold" Foreground="#FFFFFF" Margin="0,4,0,8"/>
                                    <ProgressBar x:Name="BarCpu" Style="{StaticResource SlimBar}" Maximum="100" Value="0"/>
                                </StackPanel>
                            </Border>
                            <Border Background="#111622" BorderBrush="#1D2638" BorderThickness="1" CornerRadius="10" Padding="14" Margin="3,0,3,0">
                                <StackPanel>
                                    <TextBlock Text="RAM" FontSize="10.5" Foreground="#7A8AA6"/>
                                    <TextBlock x:Name="TxtRam" Text="-- GB" FontSize="20" FontWeight="Bold" Foreground="#FFFFFF" Margin="0,6,0,10"/>
                                    <ProgressBar x:Name="BarRam" Style="{StaticResource SlimBar}" Maximum="100" Value="0"/>
                                </StackPanel>
                            </Border>
                            <Border Background="#111622" BorderBrush="#1D2638" BorderThickness="1" CornerRadius="10" Padding="14" Margin="3,0,3,0">
                                <StackPanel>
                                    <TextBlock Text="C:\ FREE" FontSize="10.5" Foreground="#7A8AA6"/>
                                    <TextBlock x:Name="TxtDisk" Text="-- GB" FontSize="24" FontWeight="Bold" Foreground="#FFFFFF" Margin="0,4,0,8"/>
                                    <ProgressBar x:Name="BarDisk" Style="{StaticResource SlimBar}" Maximum="100" Value="0" Foreground="#38BDF8"/>
                                </StackPanel>
                            </Border>
                            <Border Background="#111622" BorderBrush="#1D2638" BorderThickness="1" CornerRadius="10" Padding="14" Margin="6,0,0,0">
                                <StackPanel>
                                    <TextBlock Text="SMOOTH" FontSize="10.5" Foreground="#7A8AA6"/>
                                    <TextBlock x:Name="TxtSmooth" Text="-- MB" FontSize="24" FontWeight="Bold" Foreground="#6094F1" Margin="0,4,0,8"/>
                                    <ProgressBar Style="{StaticResource SlimBar}" Maximum="300" Value="80" Foreground="#6094F1"/>
                                </StackPanel>
                            </Border>
                        </UniformGrid>

                        <!-- Hero Game Mode Card -->
                        <Border Background="#111726" BorderBrush="#243554" BorderThickness="1" CornerRadius="12" Padding="18" Margin="0,0,0,14">
                            <Grid>
                                <StackPanel VerticalAlignment="Center">
                                    <TextBlock Text="Game Mode" FontSize="16" FontWeight="SemiBold" Foreground="#FFFFFF"/>
                                    <TextBlock Text="Pause Wallpaper Engine and switch to High Performance for cleaner frame times." FontSize="12" Foreground="#8A98B2" Margin="0,4,0,0"/>
                                </StackPanel>
                                <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
                                    <Button x:Name="BtnGameOn" Content="Turn ON" Style="{StaticResource PrimaryBtn}" Margin="0,0,8,0"/>
                                    <Button x:Name="BtnGameOff" Content="Turn OFF" Style="{StaticResource CardBtn}"/>
                                </StackPanel>
                            </Grid>
                        </Border>

                        <!-- Quick Actions Row -->
                        <UniformGrid Columns="3">
                            <Button x:Name="BtnQuickClean" Content="Clean Temp Files" Style="{StaticResource CardBtn}" Margin="0,0,6,0" Padding="14,13"/>
                            <Button x:Name="BtnQuickSync" Content="Sync Wallpaper Accent" Style="{StaticResource CardBtn}" Margin="3,0,3,0" Padding="14,13"/>
                            <Button x:Name="BtnQuickRefresh" Content="Refresh Stats" Style="{StaticResource CardBtn}" Margin="6,0,0,0" Padding="14,13"/>
                        </UniformGrid>
                    </StackPanel>
                </Grid>

                <!-- Page: Appearance -->
                <Grid x:Name="PageAppearance" Grid.Row="1" Margin="24,8,24,12" Visibility="Collapsed">
                    <StackPanel>
                        <Border Background="#111622" BorderBrush="#1D2638" BorderThickness="1" CornerRadius="12" Padding="18" Margin="0,0,0,14">
                            <StackPanel>
                                <TextBlock Text="Liquid Glass Tint" FontSize="15" FontWeight="SemiBold" Foreground="#FFFFFF"/>
                                <TextBlock x:Name="TxtTint" Text="0.30 (clear crystal)" FontSize="12" Foreground="#8A98B2" Margin="0,3,0,12"/>
                                <Slider x:Name="SldTint" Minimum="0.30" Maximum="0.95" Value="0.30" TickFrequency="0.05" IsSnapToTickEnabled="True"/>
                            </StackPanel>
                        </Border>

                        <Border Background="#111622" BorderBrush="#1D2638" BorderThickness="1" CornerRadius="12" Padding="18" Margin="0,0,0,14">
                            <StackPanel>
                                <TextBlock Text="Animation Speed" FontSize="15" FontWeight="SemiBold" Foreground="#FFFFFF"/>
                                <TextBlock Text="Applies to Smooth panels, pill morphs, hover glides, and icons." FontSize="12" Foreground="#8A98B2" Margin="0,3,0,12"/>
                                <UniformGrid Columns="3">
                                    <Button x:Name="BtnRelaxed" Content="Relaxed" Style="{StaticResource CardBtn}" Margin="0,0,6,0"/>
                                    <Button x:Name="BtnNormal" Content="Normal" Style="{StaticResource CardBtn}" Margin="3,0,3,0"/>
                                    <Button x:Name="BtnSnappy" Content="Snappy" Style="{StaticResource PrimaryBtn}" Margin="6,0,0,0"/>
                                </UniformGrid>
                            </StackPanel>
                        </Border>

                        <Border Background="#111622" BorderBrush="#1D2638" BorderThickness="1" CornerRadius="12" Padding="18">
                            <Grid>
                                <StackPanel VerticalAlignment="Center">
                                    <TextBlock Text="Wallpaper Accent Sync" FontSize="15" FontWeight="SemiBold" Foreground="#FFFFFF"/>
                                    <TextBlock Text="Matches Windows DWM, GlazeWM, and Terminal to Wallpaper Engine." FontSize="12" Foreground="#8A98B2" Margin="0,3,0,0"/>
                                </StackPanel>
                                <Button x:Name="BtnSyncColor" Content="Sync now" Style="{StaticResource PrimaryBtn}" HorizontalAlignment="Right" VerticalAlignment="Center"/>
                            </Grid>
                        </Border>
                    </StackPanel>
                </Grid>

                <!-- Page: Performance -->
                <Grid x:Name="PagePerformance" Grid.Row="1" Margin="24,8,24,12" Visibility="Collapsed">
                    <StackPanel>
                        <UniformGrid Columns="2" Margin="0,0,0,14">
                            <Border Background="#111622" BorderBrush="#1D2638" BorderThickness="1" CornerRadius="12" Padding="18" Margin="0,0,6,0">
                                <StackPanel>
                                    <TextBlock Text="Cleanup" FontSize="14" FontWeight="SemiBold" Foreground="#FFFFFF"/>
                                    <TextBlock Text="Remove stale temp files and Smooth logs." FontSize="12" Foreground="#8A98B2" Margin="0,4,0,12"/>
                                    <Button x:Name="BtnClean" Content="Clean temp &amp; logs" Style="{StaticResource CardBtn}"/>
                                </StackPanel>
                            </Border>
                            <Border Background="#111622" BorderBrush="#1D2638" BorderThickness="1" CornerRadius="12" Padding="18" Margin="6,0,0,0">
                                <StackPanel>
                                    <TextBlock Text="Benchmark" FontSize="14" FontWeight="SemiBold" Foreground="#FFFFFF"/>
                                    <TextBlock Text="Save a RAM, disk, and process snapshot." FontSize="12" Foreground="#8A98B2" Margin="0,4,0,12"/>
                                    <Button x:Name="BtnBench" Content="Save snapshot" Style="{StaticResource CardBtn}"/>
                                </StackPanel>
                            </Border>
                        </UniformGrid>

                        <UniformGrid Columns="2" Margin="0,0,0,14">
                            <Border Background="#111622" BorderBrush="#1D2638" BorderThickness="1" CornerRadius="12" Padding="18" Margin="0,0,6,0">
                                <StackPanel>
                                    <TextBlock Text="Menu Response" FontSize="14" FontWeight="SemiBold" Foreground="#FFFFFF"/>
                                    <TextBlock Text="Set MenuShowDelay to 0ms for instant menus." FontSize="12" Foreground="#8A98B2" Margin="0,4,0,12"/>
                                    <Button x:Name="BtnAnimFast" Content="Apply 0ms delay" Style="{StaticResource CardBtn}"/>
                                </StackPanel>
                            </Border>
                            <Border Background="#111622" BorderBrush="#1D2638" BorderThickness="1" CornerRadius="12" Padding="18" Margin="6,0,0,0">
                                <StackPanel>
                                    <TextBlock Text="Startup Audit" FontSize="14" FontWeight="SemiBold" Foreground="#FFFFFF"/>
                                    <TextBlock Text="Check which autostart apps eat the most RAM." FontSize="12" Foreground="#8A98B2" Margin="0,4,0,12"/>
                                    <Button x:Name="BtnStartup" Content="Run audit" Style="{StaticResource CardBtn}"/>
                                </StackPanel>
                            </Border>
                        </UniformGrid>
                    </StackPanel>
                </Grid>

                <!-- Page: Apps & Tools -->
                <Grid x:Name="PageApps" Grid.Row="1" Margin="24,8,24,12" Visibility="Collapsed">
                    <UniformGrid Columns="2">
                        <Border Background="#111622" BorderBrush="#1D2638" BorderThickness="1" CornerRadius="12" Padding="16" Margin="0,0,6,12">
                            <Grid>
                                <StackPanel VerticalAlignment="Center">
                                    <TextBlock Text="Smooth Shell" FontSize="14" FontWeight="SemiBold" Foreground="#FFFFFF"/>
                                    <TextBlock Text="Floating Liquid Glass bar &amp; Start" FontSize="11.5" Foreground="#8A98B2"/>
                                </StackPanel>
                                <Button x:Name="BtnRestartSmooth" Content="Restart" Style="{StaticResource PrimaryBtn}" HorizontalAlignment="Right"/>
                            </Grid>
                        </Border>
                        <Border Background="#111622" BorderBrush="#1D2638" BorderThickness="1" CornerRadius="12" Padding="16" Margin="6,0,0,12">
                            <Grid>
                                <StackPanel VerticalAlignment="Center">
                                    <TextBlock Text="Argus" FontSize="14" FontWeight="SemiBold" Foreground="#FFFFFF"/>
                                    <TextBlock Text="Rust task manager (Ctrl+Shift+Esc)" FontSize="11.5" Foreground="#8A98B2"/>
                                </StackPanel>
                                <Button x:Name="BtnArgus" Content="Open" Style="{StaticResource CardBtn}" HorizontalAlignment="Right"/>
                            </Grid>
                        </Border>
                        <Border Background="#111622" BorderBrush="#1D2638" BorderThickness="1" CornerRadius="12" Padding="16" Margin="0,0,6,12">
                            <Grid>
                                <StackPanel VerticalAlignment="Center">
                                    <TextBlock Text="Everything" FontSize="14" FontWeight="SemiBold" Foreground="#FFFFFF"/>
                                    <TextBlock Text="Instant NTFS file search" FontSize="11.5" Foreground="#8A98B2"/>
                                </StackPanel>
                                <Button x:Name="BtnEverything" Content="Open" Style="{StaticResource CardBtn}" HorizontalAlignment="Right"/>
                            </Grid>
                        </Border>
                        <Border Background="#111622" BorderBrush="#1D2638" BorderThickness="1" CornerRadius="12" Padding="16" Margin="6,0,0,12">
                            <Grid>
                                <StackPanel VerticalAlignment="Center">
                                    <TextBlock Text="Windhawk" FontSize="14" FontWeight="SemiBold" Foreground="#FFFFFF"/>
                                    <TextBlock Text="Explorer &amp; system UI styling mods" FontSize="11.5" Foreground="#8A98B2"/>
                                </StackPanel>
                                <Button x:Name="BtnWindhawk" Content="Open" Style="{StaticResource CardBtn}" HorizontalAlignment="Right"/>
                            </Grid>
                        </Border>
                        <Border Background="#111622" BorderBrush="#1D2638" BorderThickness="1" CornerRadius="12" Padding="16" Margin="0,0,6,12">
                            <Grid>
                                <StackPanel VerticalAlignment="Center">
                                    <TextBlock Text="GlazeWM" FontSize="14" FontWeight="SemiBold" Foreground="#FFFFFF"/>
                                    <TextBlock Text="Tiling window manager (Alt+1..9)" FontSize="11.5" Foreground="#8A98B2"/>
                                </StackPanel>
                                <Button x:Name="BtnGlaze" Content="Open" Style="{StaticResource CardBtn}" HorizontalAlignment="Right"/>
                            </Grid>
                        </Border>
                        <Border Background="#111622" BorderBrush="#1D2638" BorderThickness="1" CornerRadius="12" Padding="16" Margin="6,0,0,12">
                            <Grid>
                                <StackPanel VerticalAlignment="Center">
                                    <TextBlock Text="Files" FontSize="14" FontWeight="SemiBold" Foreground="#FFFFFF"/>
                                    <TextBlock Text="Modern tabbed file manager (Win+E)" FontSize="11.5" Foreground="#8A98B2"/>
                                </StackPanel>
                                <Button x:Name="BtnFiles" Content="Open" Style="{StaticResource CardBtn}" HorizontalAlignment="Right"/>
                            </Grid>
                        </Border>
                    </UniformGrid>
                </Grid>

                <!-- Status Bar -->
                <Border Grid.Row="2" Background="#0C1019" CornerRadius="0,0,14,0" BorderBrush="#1A2233" BorderThickness="0,1,0,0" Padding="24,0">
                    <TextBlock x:Name="TxtLog" Text="Ready." FontFamily="Cascadia Mono" FontSize="11" Foreground="#8A98B2" VerticalAlignment="Center" TextTrimming="CharacterEllipsis"/>
                </Border>
            </Grid>
        </Grid>
    </Border>
</Window>
"@

$reader = New-Object System.Xml.XmlNodeReader $xaml
$win = [Windows.Markup.XamlReader]::Load($reader)
$f = { param($n) $win.FindName($n) }

# Draggable custom chrome
(& $f "TitleBar").Add_MouseLeftButtonDown({ $win.DragMove() })
(& $f "DragBrand").Add_MouseLeftButtonDown({ $win.DragMove() })
(& $f "BtnMin").Add_Click({ $win.WindowState = "Minimized" })
(& $f "BtnClose").Add_Click({ $win.Close() })

$TxtPageTitle = & $f "TxtPageTitle"
$TxtLog = & $f "TxtLog"
$TxtCpu = & $f "TxtCpu"
$TxtRam = & $f "TxtRam"
$TxtDisk = & $f "TxtDisk"
$TxtSmooth = & $f "TxtSmooth"
$BarCpu = & $f "BarCpu"
$BarRam = & $f "BarRam"
$BarDisk = & $f "BarDisk"
$TxtSideGpu = & $f "TxtSideGpu"
$TxtTint = & $f "TxtTint"
$SldTint = & $f "SldTint"

$pages = @{
    Overview    = & $f "PageOverview"
    Appearance  = & $f "PageAppearance"
    Performance = & $f "PagePerformance"
    Apps        = & $f "PageApps"
}

function Show-Page([string]$name, [string]$title) {
    foreach ($k in $pages.Keys) { $pages[$k].Visibility = if ($k -eq $name) { "Visible" } else { "Collapsed" } }
    $TxtPageTitle.Text = $title
}

(& $f "NavOverview").Add_Checked({ Show-Page "Overview" "Overview" })
(& $f "NavAppearance").Add_Checked({ Show-Page "Appearance" "Appearance" })
(& $f "NavPerformance").Add_Checked({ Show-Page "Performance" "Performance" })
(& $f "NavApps").Add_Checked({ Show-Page "Apps" "Apps & Tools" })

function Update-Stats {
    try {
        $os = Get-CimInstance Win32_OperatingSystem
        $tot = $os.TotalVisibleMemorySize / 1MB
        $used = ($os.TotalVisibleMemorySize - $os.FreePhysicalMemory) / 1MB
        $cpu = [int](Get-CimInstance Win32_Processor | Measure-Object LoadPercentage -Average).Average
        $drv = Get-PSDrive C
        $freeGB = [Math]::Round($drv.Free / 1GB, 1)
        $totDisk = ($drv.Used + $drv.Free) / 1GB
        $sm = [Math]::Round(((Get-Process -Name "smooth" -ErrorAction SilentlyContinue | Measure-Object WorkingSet64 -Sum).Sum / 1MB), 1)
        $TxtCpu.Text = "$cpu%"
        $BarCpu.Value = [Math]::Min(100, $cpu)
        $TxtRam.Text = "$([Math]::Round($used,1)) / $([Math]::Round($tot,0)) GB"
        $BarRam.Value = [Math]::Min(100, [int](($used / $tot) * 100))
        $TxtDisk.Text = "$freeGB GB"
        $BarDisk.Value = [Math]::Min(100, [int](($freeGB / [Math]::Max(1, $totDisk)) * 100))
        $TxtSmooth.Text = "$sm MB"
        $gpu = (Get-CimInstance Win32_VideoController | Select-Object -First 1 -ExpandProperty Name)
        if ($gpu) { $TxtSideGpu.Text = $gpu }
    } catch {}
}

$SldTint.Add_ValueChanged({
    $v = [Math]::Round($SldTint.Value, 2)
    $label = if ($v -le 0.35) { "clear crystal" } elseif ($v -le 0.60) { "balanced glass" } else { "frosted" }
    $TxtTint.Text = "$v ($label)"
})

(& $f "BtnUpdate").Add_Click({ $TxtLog.Text = Run-Ctl @("-Action", "update") })
(& $f "BtnGameOn").Add_Click({ $TxtLog.Text = Run-Ctl @("-Action", "game-on"); Update-Stats })
(& $f "BtnGameOff").Add_Click({ $TxtLog.Text = Run-Ctl @("-Action", "game-off"); Update-Stats })
(& $f "BtnQuickClean").Add_Click({ $TxtLog.Text = Run-Ctl @("-Action", "clean"); Update-Stats })
(& $f "BtnQuickSync").Add_Click({ $TxtLog.Text = Run-Ctl @("-Action", "sync-color") })
(& $f "BtnQuickRefresh").Add_Click({ Update-Stats; $TxtLog.Text = "stats refreshed" })
(& $f "BtnSyncColor").Add_Click({ $TxtLog.Text = Run-Ctl @("-Action", "sync-color") })
(& $f "BtnClean").Add_Click({ $TxtLog.Text = Run-Ctl @("-Action", "clean"); Update-Stats })
(& $f "BtnBench").Add_Click({ $TxtLog.Text = Run-Ctl @("-Action", "benchmark") })
(& $f "BtnAnimFast").Add_Click({ $TxtLog.Text = Run-Ctl @("-Action", "anim-fast") })
(& $f "BtnStartup").Add_Click({ $TxtLog.Text = Run-Ctl @("-Action", "startup-audit") })
(& $f "BtnRestartSmooth").Add_Click({ $null = Run-Ctl @("-Action", "restart-smooth"); Update-Stats; $TxtLog.Text = "restarted smooth" })
(& $f "BtnArgus").Add_Click({ $null = Run-Ctl @("-Action", "argus"); $TxtLog.Text = "opened argus" })
(& $f "BtnEverything").Add_Click({
    if (Test-Path "C:\Program Files\Everything\Everything.exe") { Start-Process "C:\Program Files\Everything\Everything.exe"; $TxtLog.Text = "opened everything" }
    else { $TxtLog.Text = "everything not installed" }
})
(& $f "BtnWindhawk").Add_Click({
    if (Test-Path "C:\Program Files\Windhawk\windhawk.exe") { Start-Process "C:\Program Files\Windhawk\windhawk.exe"; $TxtLog.Text = "opened windhawk" }
    else { $TxtLog.Text = "windhawk not installed" }
})
(& $f "BtnGlaze").Add_Click({
    if (Test-Path "C:\Program Files\glzr.io\GlazeWM\glazewm.exe") { Start-Process "C:\Program Files\glzr.io\GlazeWM\glazewm.exe"; $TxtLog.Text = "opened glazewm" }
    else { $TxtLog.Text = "glazewm not installed" }
})
(& $f "BtnFiles").Add_Click({
    $fl = "$env:LOCALAPPDATA\Files\Files.App.Launcher.exe"
    if (Test-Path $fl) { Start-Process $fl; $TxtLog.Text = "opened files" }
    else { $TxtLog.Text = "files not installed" }
})

(& $f "BtnRelaxed").Add_Click({ $TxtLog.Text = Run-Ctl @("-Action", "smooth-style", "-Tint", "$([Math]::Round($SldTint.Value,2))", "-Speed", "relaxed") })
(& $f "BtnNormal").Add_Click({ $TxtLog.Text = Run-Ctl @("-Action", "smooth-style", "-Tint", "$([Math]::Round($SldTint.Value,2))", "-Speed", "normal") })
(& $f "BtnSnappy").Add_Click({ $TxtLog.Text = Run-Ctl @("-Action", "smooth-style", "-Tint", "$([Math]::Round($SldTint.Value,2))", "-Speed", "snappy") })

Update-Stats
$null = $win.ShowDialog()
