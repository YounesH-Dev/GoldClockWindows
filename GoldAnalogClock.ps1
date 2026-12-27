#Requires -Version 5.1
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms

try {
    # Single-instance guard
    $createdNew = $false
    $mutex = New-Object System.Threading.Mutex($true, 'Local\GoldAnalogClockWidget_SingleInstance', [ref]$createdNew)
    if (-not $createdNew) {
        exit 0
    }

    # Optional Win32 helper to hide widget from Alt+Tab (WS_EX_TOOLWINDOW)
    $win32Loaded = $false
    try {
        Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public static class ClockWin32 {
    public const int GWL_EXSTYLE = -20;
    public const int WS_EX_TOOLWINDOW = 0x00000080;
    [DllImport("user32.dll")]
    public static extern int GetWindowLong(IntPtr hwnd, int index);
    [DllImport("user32.dll")]
    public static extern int SetWindowLong(IntPtr hwnd, int index, int newStyle);
}
"@ -ErrorAction Stop
        $win32Loaded = $true
    } catch { }

    # Paths & settings
    $script:appDir       = Join-Path $env:APPDATA 'GoldAnalogClock'
    $script:settingsPath = Join-Path $script:appDir 'settings.json'
    $script:vbsPath      = Join-Path $script:appDir 'LaunchSilent.vbs'
    $script:runRegPath   = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
    $script:runRegName   = 'GoldAnalogClockWidget'

    $script:settings = [ordered]@{
        Theme       = 'ChampagneGold'
        Size        = 240
        Opacity     = 0.96
        Topmost     = $false
        Locked      = $false
        SmoothSweep = $true
        ShowDate    = $true
        Left        = -1
        Top         = -1
    }

    if (Test-Path $script:settingsPath) {
        try {
            $loaded = Get-Content -Path $script:settingsPath -Raw -Encoding UTF8 | ConvertFrom-Json
            foreach ($key in @($script:settings.Keys)) {
                if ($null -ne $loaded.$key) {
                    $script:settings[$key] = $loaded.$key
                }
            }
        } catch { }
    }

    function Save-ClockSettings {
        try {
            if (-not (Test-Path $script:appDir)) {
                New-Item -ItemType Directory -Path $script:appDir -Force | Out-Null
            }
            $json = $script:settings | ConvertTo-Json -Depth 3
            [System.IO.File]::WriteAllText($script:settingsPath, $json, (New-Object System.Text.UTF8Encoding $true))
        } catch { }
    }

    function Test-AutoStart {
        try {
            $val = (Get-ItemProperty -Path $script:runRegPath -Name $script:runRegName -ErrorAction SilentlyContinue).($script:runRegName)
            return (-not [string]::IsNullOrWhiteSpace($val))
        } catch { return $false }
    }

    function Set-AutoStart([bool]$enable) {
        try {
            if ($enable) {
                Set-ItemProperty -Path $script:runRegPath -Name $script:runRegName -Value ('wscript.exe "' + $script:vbsPath + '"')
            } else {
                Remove-ItemProperty -Path $script:runRegPath -Name $script:runRegName -ErrorAction SilentlyContinue
            }
        } catch { }
    }

    # Persian calendar helpers
    $script:persianCalendar = New-Object System.Globalization.PersianCalendar
    $script:persianWeekdays = @('یکشنبه', 'دوشنبه', 'سه‌شنبه', 'چهارشنبه', 'پنجشنبه', 'جمعه', 'شنبه')
    $script:persianMonths   = @('', 'فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور', 'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند')
    $script:persianDigits   = @('۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹')

    function ConvertTo-PersianDigits([string]$text) {
        $sb = New-Object System.Text.StringBuilder
        foreach ($ch in $text.ToCharArray()) {
            if ($ch -ge '0' -and $ch -le '9') {
                [void]$sb.Append($script:persianDigits[[int]$ch - 48])
            } else {
                [void]$sb.Append($ch)
            }
        }
        return $sb.ToString()
    }

    # Bright, uplifting themes
    $script:themes = @{
        ChampagneGold = @{
            Bezel1      = '#F6E2A1'
            Bezel2      = '#D4AF37'
            Bezel3      = '#A67C1E'
            InnerRing   = '#E8D28B'
            DialCenter  = '#FFFDF7'
            DialEdge    = '#F5EBD0'
            MajorTick   = '#8C6419'
            MinorTick   = '#CBB07A'
            Numeral     = '#4A3412'
            HourHand    = '#3B280E'
            MinuteHand  = '#5E4218'
            SecondHand  = '#D95D24'
            PinOuter    = '#D4AF37'
            PinInner    = '#FFFDF7'
            DateBg      = '#F3E5BE'
            DateBorder  = '#D4AF37'
            DateText    = '#3B280E'
        }
        SunnyCream = @{
            Bezel1      = '#FFE885'
            Bezel2      = '#F0B92B'
            Bezel3      = '#C98A12'
            InnerRing   = '#F7D97E'
            DialCenter  = '#FFFFF4'
            DialEdge    = '#FFF3C4'
            MajorTick   = '#A16207'
            MinorTick   = '#D9B45A'
            Numeral     = '#573B0C'
            HourHand    = '#452E09'
            MinuteHand  = '#704C10'
            SecondHand  = '#E11D48'
            PinOuter    = '#EAB308'
            PinInner    = '#FFFFF4'
            DateBg      = '#FDE68A'
            DateBorder  = '#EAB308'
            DateText    = '#452E09'
        }
        FrostedGlass = @{
            Bezel1      = '#FFFFFF'
            Bezel2      = '#E6D3A3'
            Bezel3      = '#C4A86B'
            InnerRing   = '#F0E6CC'
            DialCenter  = '#D8FFFFFF'
            DialEdge    = '#B8F7F0DC'
            MajorTick   = '#6B5220'
            MinorTick   = '#A89468'
            Numeral     = '#3A2C12'
            HourHand    = '#2C210D'
            MinuteHand  = '#4E3B18'
            SecondHand  = '#D97706'
            PinOuter    = '#C9A227'
            PinInner    = '#FFFFFF'
            DateBg      = '#D8FFF9E6'
            DateBorder  = '#C9A227'
            DateText    = '#2C210D'
        }
    }

    function Get-Color([string]$hex) {
        return [System.Windows.Media.ColorConverter]::ConvertFromString($hex)
    }

    function Get-Brush([string]$hex) {
        return (New-Object System.Windows.Media.SolidColorBrush (Get-Color $hex))
    }

    # WPF XAML layout
    [xml]$xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Gold Analog Clock"
        Width="240" Height="240"
        WindowStyle="None"
        AllowsTransparency="True"
        Background="Transparent"
        ShowInTaskbar="False"
        ResizeMode="NoResize">
    <Viewbox Stretch="Uniform">
        <Canvas x:Name="ClockCanvas" Width="320" Height="320" Background="Transparent">
            <Ellipse x:Name="OuterBezel" Width="292" Height="292" Canvas.Left="14" Canvas.Top="14">
                <Ellipse.Effect>
                    <DropShadowEffect Color="#40332000" BlurRadius="16" ShadowDepth="4" Opacity="0.45"/>
                </Ellipse.Effect>
                <Ellipse.Fill>
                    <LinearGradientBrush StartPoint="0.15,0.1" EndPoint="0.85,0.9">
                        <GradientStop x:Name="BezelStop1" Color="#F6E2A1" Offset="0.0"/>
                        <GradientStop x:Name="BezelStop2" Color="#D4AF37" Offset="0.5"/>
                        <GradientStop x:Name="BezelStop3" Color="#A67C1E" Offset="1.0"/>
                    </LinearGradientBrush>
                </Ellipse.Fill>
            </Ellipse>

            <Ellipse x:Name="InnerRim" Width="274" Height="274" Canvas.Left="23" Canvas.Top="23" Fill="#E8D28B"/>

            <Ellipse x:Name="DialFace" Width="266" Height="266" Canvas.Left="27" Canvas.Top="27">
                <Ellipse.Fill>
                    <RadialGradientBrush Center="0.45,0.38" GradientOrigin="0.42,0.35" RadiusX="0.65" RadiusY="0.65">
                        <GradientStop x:Name="DialStop1" Color="#FFFDF7" Offset="0.0"/>
                        <GradientStop x:Name="DialStop2" Color="#F5EBD0" Offset="1.0"/>
                    </RadialGradientBrush>
                </Ellipse.Fill>
            </Ellipse>

            <Ellipse Width="220" Height="110" Canvas.Left="50" Canvas.Top="34" IsHitTestVisible="False">
                <Ellipse.Fill>
                    <LinearGradientBrush StartPoint="0.5,0" EndPoint="0.5,1">
                        <GradientStop Color="#44FFFFFF" Offset="0.0"/>
                        <GradientStop Color="#00FFFFFF" Offset="1.0"/>
                    </LinearGradientBrush>
                </Ellipse.Fill>
            </Ellipse>

            <Canvas x:Name="TicksCanvas" Width="320" Height="320" IsHitTestVisible="False"/>

            <!-- Larger Persian Day-Date Pill -->
            <Border x:Name="DateBox" Width="154" Height="34" Canvas.Left="83" Canvas.Top="194"
                    CornerRadius="9" BorderThickness="1.4" Padding="8,2"
                    Background="#F3E5BE" BorderBrush="#D4AF37"
                    FlowDirection="RightToLeft" IsHitTestVisible="False">
                <Viewbox Stretch="Uniform" StretchDirection="DownOnly" HorizontalAlignment="Center" VerticalAlignment="Center">
                    <TextBlock x:Name="DateText" Text="یکشنبه ۶ دی" FontSize="17" FontWeight="Bold"
                               FontFamily="AradFD, Vazirmatn, Tahoma, Segoe UI" Foreground="#3B280E"
                               HorizontalAlignment="Center" VerticalAlignment="Center"/>
                </Viewbox>
            </Border>

            <Rectangle x:Name="HourHand" Width="7.5" Height="78" RadiusX="3.75" RadiusY="3.75"
                       Canvas.Left="156.25" Canvas.Top="96" Fill="#3B280E" IsHitTestVisible="False">
                <Rectangle.Effect>
                    <DropShadowEffect Color="#33000000" BlurRadius="4" ShadowDepth="2" Opacity="0.35"/>
                </Rectangle.Effect>
                <Rectangle.RenderTransform>
                    <RotateTransform x:Name="HourRotate" CenterX="3.75" CenterY="64" Angle="0"/>
                </Rectangle.RenderTransform>
            </Rectangle>

            <Rectangle x:Name="MinuteHand" Width="5" Height="112" RadiusX="2.5" RadiusY="2.5"
                       Canvas.Left="157.5" Canvas.Top="64" Fill="#5E4218" IsHitTestVisible="False">
                <Rectangle.Effect>
                    <DropShadowEffect Color="#33000000" BlurRadius="4" ShadowDepth="2" Opacity="0.3"/>
                </Rectangle.Effect>
                <Rectangle.RenderTransform>
                    <RotateTransform x:Name="MinuteRotate" CenterX="2.5" CenterY="96" Angle="0"/>
                </Rectangle.RenderTransform>
            </Rectangle>

            <Rectangle x:Name="SecondHand" Width="2.4" Height="128" RadiusX="1.2" RadiusY="1.2"
                       Canvas.Left="158.8" Canvas.Top="52" Fill="#D95D24" IsHitTestVisible="False">
                <Rectangle.RenderTransform>
                    <RotateTransform x:Name="SecondRotate" CenterX="1.2" CenterY="108" Angle="0"/>
                </Rectangle.RenderTransform>
            </Rectangle>

            <Ellipse x:Name="CenterPinOuter" Width="15" Height="15" Canvas.Left="152.5" Canvas.Top="152.5"
                     Fill="#D4AF37" IsHitTestVisible="False"/>
            <Ellipse x:Name="CenterPinInner" Width="6" Height="6" Canvas.Left="157" Canvas.Top="157"
                     Fill="#FFFDF7" IsHitTestVisible="False"/>
        </Canvas>
    </Viewbox>
</Window>
"@

    $reader = New-Object System.Xml.XmlNodeReader $xaml
    $script:window = [Windows.Markup.XamlReader]::Load($reader)

    $script:BezelStop1     = $script:window.FindName('BezelStop1')
    $script:BezelStop2     = $script:window.FindName('BezelStop2')
    $script:BezelStop3     = $script:window.FindName('BezelStop3')
    $script:InnerRim       = $script:window.FindName('InnerRim')
    $script:DialStop1      = $script:window.FindName('DialStop1')
    $script:DialStop2      = $script:window.FindName('DialStop2')
    $script:TicksCanvas    = $script:window.FindName('TicksCanvas')
    $script:DateBox        = $script:window.FindName('DateBox')
    $script:DateText       = $script:window.FindName('DateText')
    $script:HourHand       = $script:window.FindName('HourHand')
    $script:MinuteHand     = $script:window.FindName('MinuteHand')
    $script:SecondHand     = $script:window.FindName('SecondHand')
    $script:HourRotate     = $script:window.FindName('HourRotate')
    $script:MinuteRotate   = $script:window.FindName('MinuteRotate')
    $script:SecondRotate   = $script:window.FindName('SecondRotate')
    $script:CenterPinOuter = $script:window.FindName('CenterPinOuter')
    $script:CenterPinInner = $script:window.FindName('CenterPinInner')

    function Build-DialMarks($theme) {
        $script:TicksCanvas.Children.Clear()
        $cx = 160.0
        $cy = 160.0
        $majorBrush = Get-Brush $theme.MajorTick
        $minorBrush = Get-Brush $theme.MinorTick
        $numBrush   = Get-Brush $theme.Numeral

        for ($i = 0; $i -lt 60; $i++) {
            $angleRad = ($i * 6.0 - 90.0) * [Math]::PI / 180.0
            $isMajor  = ($i % 5 -eq 0)
            $rOuter   = 123.0
            $rInner   = if ($isMajor) { 111.0 } else { 117.0 }

            $line = New-Object System.Windows.Shapes.Line
            $line.X1 = $cx + $rInner * [Math]::Cos($angleRad)
            $line.Y1 = $cy + $rInner * [Math]::Sin($angleRad)
            $line.X2 = $cx + $rOuter * [Math]::Cos($angleRad)
            $line.Y2 = $cy + $rOuter * [Math]::Sin($angleRad)
            $line.Stroke = if ($isMajor) { $majorBrush } else { $minorBrush }
            $line.StrokeThickness = if ($isMajor) { 2.8 } else { 1.2 }
            $line.StrokeStartLineCap = 'Round'
            $line.StrokeEndLineCap   = 'Round'
            [void]$script:TicksCanvas.Children.Add($line)
        }

        for ($h = 1; $h -le 12; $h++) {
            $angleRad = ($h * 30.0 - 90.0) * [Math]::PI / 180.0
            $rNum     = 94.0
            $tb = New-Object System.Windows.Controls.TextBlock
            $tb.Text = $h.ToString()
            $tb.FontFamily = New-Object System.Windows.Media.FontFamily('AradFD, Segoe UI')
            $tb.FontSize = if ($h % 3 -eq 0) { 20 } else { 16.5 }
            $tb.FontWeight = if ($h % 3 -eq 0) { 'Bold' } else { 'SemiBold' }
            $tb.Foreground = $numBrush
            $tb.Width = 34
            $tb.Height = 26
            $tb.TextAlignment = 'Center'
            [System.Windows.Controls.Canvas]::SetLeft($tb, ($cx + $rNum * [Math]::Cos($angleRad)) - 17)
            [System.Windows.Controls.Canvas]::SetTop($tb,  ($cy + $rNum * [Math]::Sin($angleRad)) - 13)
            [void]$script:TicksCanvas.Children.Add($tb)
        }
    }

    function Apply-Theme([string]$themeName) {
        if (-not $script:themes.ContainsKey($themeName)) { $themeName = 'ChampagneGold' }
        $script:settings.Theme = $themeName
        $t = $script:themes[$themeName]

        $script:BezelStop1.Color      = Get-Color $t.Bezel1
        $script:BezelStop2.Color      = Get-Color $t.Bezel2
        $script:BezelStop3.Color      = Get-Color $t.Bezel3
        $script:InnerRim.Fill         = Get-Brush $t.InnerRing
        $script:DialStop1.Color       = Get-Color $t.DialCenter
        $script:DialStop2.Color       = Get-Color $t.DialEdge
        $script:HourHand.Fill         = Get-Brush $t.HourHand
        $script:MinuteHand.Fill       = Get-Brush $t.MinuteHand
        $script:SecondHand.Fill       = Get-Brush $t.SecondHand
        $script:CenterPinOuter.Fill   = Get-Brush $t.PinOuter
        $script:CenterPinInner.Fill   = Get-Brush $t.PinInner
        $script:DateBox.Background    = Get-Brush $t.DateBg
        $script:DateBox.BorderBrush   = Get-Brush $t.DateBorder
        $script:DateText.Foreground   = Get-Brush $t.DateText

        Build-DialMarks $t
        Save-ClockSettings
    }

    function Apply-WindowPrefs {
        $script:window.Width   = [double]$script:settings.Size
        $script:window.Height  = [double]$script:settings.Size
        $script:window.Opacity = [double]$script:settings.Opacity
        $script:window.Topmost = [bool]$script:settings.Topmost
        $script:DateBox.Visibility = if ($script:settings.ShowDate) { 'Visible' } else { 'Collapsed' }
    }

    # Initial position
    $workArea = [System.Windows.SystemParameters]::WorkArea
    if ($script:settings.Left -lt 0 -or $script:settings.Top -lt 0 -or
        $script:settings.Left -gt ($workArea.Right - 40) -or $script:settings.Top -gt ($workArea.Bottom - 40)) {
        $script:window.Left = $workArea.Right - [double]$script:settings.Size - 28
        $script:window.Top  = $workArea.Top + 28
    } else {
        $script:window.Left = [double]$script:settings.Left
        $script:window.Top  = [double]$script:settings.Top
    }

    if ($win32Loaded) {
        $script:window.Add_SourceInitialized({
            try {
                $helper = New-Object System.Windows.Interop.WindowInteropHelper($script:window)
                $exStyle = [ClockWin32]::GetWindowLong($helper.Handle, [ClockWin32]::GWL_EXSTYLE)
                [void][ClockWin32]::SetWindowLong($helper.Handle, [ClockWin32]::GWL_EXSTYLE, ($exStyle -bor [ClockWin32]::WS_EX_TOOLWINDOW))
            } catch { }
        })
    }

    $script:window.Add_MouseLeftButtonDown({
        if (-not $script:settings.Locked) {
            try {
                $script:window.DragMove()
                $script:settings.Left = [Math]::Round($script:window.Left)
                $script:settings.Top  = [Math]::Round($script:window.Top)
                Save-ClockSettings
            } catch { }
        }
    })

    $script:timer = New-Object System.Windows.Threading.DispatcherTimer
    function Sync-TimerInterval {
        $script:timer.Interval = if ($script:settings.SmoothSweep) {
            [TimeSpan]::FromMilliseconds(60)
        } else {
            [TimeSpan]::FromMilliseconds(250)
        }
    }

    $script:lastDateKey = ''
    function Update-ClockHands {
        $now = [DateTime]::Now
        $sec = if ($script:settings.SmoothSweep) { $now.Second + ($now.Millisecond / 1000.0) } else { [double]$now.Second }
        $min = $now.Minute + ($sec / 60.0)
        $hr  = ($now.Hour % 12) + ($min / 60.0)

        $script:HourRotate.Angle   = $hr * 30.0
        $script:MinuteRotate.Angle = $min * 6.0
        $script:SecondRotate.Angle = $sec * 6.0

        # Refresh Persian weekday + date only when day changes
        $dateKey = $now.ToString('yyyyMMdd')
        if ($dateKey -ne $script:lastDateKey) {
            $script:lastDateKey = $dateKey
            try {
                $weekday   = $script:persianWeekdays[[int]$now.DayOfWeek]
                $dayNum    = ConvertTo-PersianDigits ($script:persianCalendar.GetDayOfMonth($now).ToString())
                $monthName = $script:persianMonths[$script:persianCalendar.GetMonth($now)]
                $script:DateText.Text = "$weekday  $dayNum $monthName"
            } catch {
                $script:DateText.Text = $now.ToString('ddd dd')
            }
        }
    }

    $script:timer.Add_Tick({ Update-ClockHands })

    # Persian RTL Right-Click Menu
    $menu = New-Object System.Windows.Controls.ContextMenu
    $menu.FlowDirection = 'RightToLeft'
    $menu.FontFamily = New-Object System.Windows.Media.FontFamily('AradFD, Segoe UI')

    $themeMenu = New-Object System.Windows.Controls.MenuItem
    $themeMenu.Header = 'انتخاب تم رنگی'
    $themeItems = [ordered]@{
        ChampagneGold = 'طلایی شامپاینی و عاجی'
        SunnyCream    = 'آفتابی و کرم روشن'
        FrostedGlass  = 'شیشه‌ای روشن'
    }
    foreach ($k in $themeItems.Keys) {
        $mi = New-Object System.Windows.Controls.MenuItem
        $mi.Header = $themeItems[$k]
        $mi.Tag = $k
        $mi.IsCheckable = $true
        $mi.IsChecked = ($script:settings.Theme -eq $k)
        $mi.Add_Click({
            param($sender, $e)
            foreach ($item in $sender.Parent.Items) { $item.IsChecked = ($item.Tag -eq $sender.Tag) }
            Apply-Theme $sender.Tag
        })
        [void]$themeMenu.Items.Add($mi)
    }
    [void]$menu.Items.Add($themeMenu)

    $sizeMenu = New-Object System.Windows.Controls.MenuItem
    $sizeMenu.Header = 'اندازه ساعت'
    $sizeOptions = [ordered]@{
        160 = 'کوچک (160px)'
        240 = 'متوسط (240px)'
        320 = 'بزرگ (320px)'
        400 = 'خیلی بزرگ (400px)'
    }
    foreach ($sz in $sizeOptions.Keys) {
        $mi = New-Object System.Windows.Controls.MenuItem
        $mi.Header = $sizeOptions[$sz]
        $mi.Tag = $sz
        $mi.IsCheckable = $true
        $mi.IsChecked = ([int]$script:settings.Size -eq $sz)
        $mi.Add_Click({
            param($sender, $e)
            foreach ($item in $sender.Parent.Items) { $item.IsChecked = ($item.Tag -eq $sender.Tag) }
            $script:settings.Size = [int]$sender.Tag
            Apply-WindowPrefs
            Save-ClockSettings
        })
        [void]$sizeMenu.Items.Add($mi)
    }
    [void]$menu.Items.Add($sizeMenu)

    $opMenu = New-Object System.Windows.Controls.MenuItem
    $opMenu.Header = 'شفافیت'
    foreach ($op in @(1.0, 0.90, 0.80, 0.70, 0.55)) {
        $mi = New-Object System.Windows.Controls.MenuItem
        $mi.Header = ("{0}%" -f [int]($op * 100))
        $mi.Tag = $op
        $mi.IsCheckable = $true
        $mi.IsChecked = ([Math]::Abs([double]$script:settings.Opacity - $op) -lt 0.03)
        $mi.Add_Click({
            param($sender, $e)
            foreach ($item in $sender.Parent.Items) { $item.IsChecked = ($item.Tag -eq $sender.Tag) }
            $script:settings.Opacity = [double]$sender.Tag
            Apply-WindowPrefs
            Save-ClockSettings
        })
        [void]$opMenu.Items.Add($mi)
    }
    [void]$menu.Items.Add($opMenu)
    [void]$menu.Items.Add((New-Object System.Windows.Controls.Separator))

    $miSmooth = New-Object System.Windows.Controls.MenuItem
    $miSmooth.Header = 'حرکت نرم عقربه ثانیه'
    $miSmooth.IsCheckable = $true
    $miSmooth.IsChecked = [bool]$script:settings.SmoothSweep
    $miSmooth.Add_Click({
        param($sender, $e)
        $script:settings.SmoothSweep = $sender.IsChecked
        Sync-TimerInterval
        Save-ClockSettings
    })
    [void]$menu.Items.Add($miSmooth)

    $miDate = New-Object System.Windows.Controls.MenuItem
    $miDate.Header = 'نمایش روز هفته و تاریخ شمسی'
    $miDate.IsCheckable = $true
    $miDate.IsChecked = [bool]$script:settings.ShowDate
    $miDate.Add_Click({
        param($sender, $e)
        $script:settings.ShowDate = $sender.IsChecked
        Apply-WindowPrefs
        Save-ClockSettings
    })
    [void]$menu.Items.Add($miDate)

    $miTop = New-Object System.Windows.Controls.MenuItem
    $miTop.Header = 'همیشه روی پنجره‌ها'
    $miTop.IsCheckable = $true
    $miTop.IsChecked = [bool]$script:settings.Topmost
    $miTop.Add_Click({
        param($sender, $e)
        $script:settings.Topmost = $sender.IsChecked
        Apply-WindowPrefs
        Save-ClockSettings
    })
    [void]$menu.Items.Add($miTop)

    $miLock = New-Object System.Windows.Controls.MenuItem
    $miLock.Header = 'قفل موقعیت روی دسکتاپ'
    $miLock.IsCheckable = $true
    $miLock.IsChecked = [bool]$script:settings.Locked
    $miLock.Add_Click({
        param($sender, $e)
        $script:settings.Locked = $sender.IsChecked
        Save-ClockSettings
    })
    [void]$menu.Items.Add($miLock)

    $miStartup = New-Object System.Windows.Controls.MenuItem
    $miStartup.Header = 'اجرای خودکار با ویندوز'
    $miStartup.IsCheckable = $true
    $miStartup.IsChecked = (Test-AutoStart)
    $miStartup.Add_Click({
        param($sender, $e)
        Set-AutoStart $sender.IsChecked
    })
    [void]$menu.Items.Add($miStartup)

    [void]$menu.Items.Add((New-Object System.Windows.Controls.Separator))

    $miExit = New-Object System.Windows.Controls.MenuItem
    $miExit.Header = 'بستن ساعت'
    $miExit.Add_Click({
        $script:timer.Stop()
        $script:window.Close()
    })
    [void]$menu.Items.Add($miExit)

    $script:window.ContextMenu = $menu

    Apply-Theme $script:settings.Theme
    Apply-WindowPrefs
    Update-ClockHands
    Sync-TimerInterval
    $script:timer.Start()

    [void]$script:window.ShowDialog()
    $script:timer.Stop()
    $mutex.ReleaseMutex()
    $mutex.Dispose()
} catch {
    [System.Windows.Forms.MessageBox]::Show("خطا در اجرای ویجیت ساعت:`n`n" + $_.Exception.Message, 'Gold Analog Clock', 'OK', 'Error') | Out-Null
}
