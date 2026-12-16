#requires -Version 7.5
<#
  Opens two windows, one light and one dark, showing Windows 11 buttons in
  every state, for use as a design reference. Needs Windows 11 and PowerShell
  7.5 or later, the first version that includes Microsoft's Fluent theme.

    pwsh -ExecutionPolicy Bypass -File .\windows-reference.ps1

  Nothing is installed or changed. Close both windows to finish.
#>
$ErrorActionPreference = 'Stop'

if (-not $IsWindows) { throw 'This script only runs on Windows.' }
if ([Threading.Thread]::CurrentThread.GetApartmentState() -ne 'STA') {
    throw 'Start PowerShell with -STA and run this script again.'
}

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms, System.Drawing
Add-Type -AssemblyName PresentationFramework.Fluent -ErrorAction SilentlyContinue

Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;

public static class ReferenceNative
{
    [StructLayout(LayoutKind.Sequential)]
    struct RECT { public int Left, Top, Right, Bottom; }

    [DllImport("uxtheme.dll", CharSet = CharSet.Unicode)]
    static extern IntPtr OpenThemeData(IntPtr hwnd, string classList);
    [DllImport("uxtheme.dll")]
    static extern int CloseThemeData(IntPtr theme);
    [DllImport("uxtheme.dll")]
    static extern int DrawThemeBackground(IntPtr theme, IntPtr hdc, int part, int state, ref RECT rect, IntPtr clip);
    [DllImport("uxtheme.dll")]
    static extern int GetThemeColor(IntPtr theme, int part, int state, int property, out int color);
    [DllImport("dwmapi.dll")]
    static extern int DwmSetWindowAttribute(IntPtr hwnd, int attribute, ref int value, int size);
    [DllImport("user32.dll")]
    static extern IntPtr GetDC(IntPtr hwnd);
    [DllImport("user32.dll")]
    static extern int ReleaseDC(IntPtr hwnd, IntPtr hdc);
    [DllImport("gdi32.dll")]
    static extern int GetDeviceCaps(IntPtr hdc, int index);
    [DllImport("gdi32.dll")]
    public static extern bool DeleteObject(IntPtr handle);

    // Draws a push button (part 1). Returns its text colour as a COLORREF,
    // -1 if the theme does not define one, or -2 if the theme is unavailable.
    public static int DrawButton(string classList, IntPtr hdc, int state, int x, int y, int width, int height)
    {
        IntPtr theme = OpenThemeData(IntPtr.Zero, classList);
        if (theme == IntPtr.Zero) return -2;
        try
        {
            RECT rect = new RECT { Left = x, Top = y, Right = x + width, Bottom = y + height };
            if (DrawThemeBackground(theme, hdc, 1, state, ref rect, IntPtr.Zero) != 0) return -2;
            int color;
            const int TMT_TEXTCOLOR = 3803;
            return GetThemeColor(theme, 1, state, TMT_TEXTCOLOR, out color) == 0 ? color : -1;
        }
        finally { CloseThemeData(theme); }
    }

    public static void SetDarkTitleBar(IntPtr hwnd, bool dark)
    {
        int value = dark ? 1 : 0;
        const int DWMWA_USE_IMMERSIVE_DARK_MODE = 20;
        DwmSetWindowAttribute(hwnd, DWMWA_USE_IMMERSIVE_DARK_MODE, ref value, sizeof(int));
    }

    // Above 1 when Windows is enlarging this process because it is not DPI aware.
    public static double BitmapScale()
    {
        IntPtr hdc = GetDC(IntPtr.Zero);
        const int VERTRES = 10, DESKTOPVERTRES = 117;
        double scale = (double)GetDeviceCaps(hdc, DESKTOPVERTRES) / GetDeviceCaps(hdc, VERTRES);
        ReleaseDC(IntPtr.Zero, hdc);
        return scale;
    }
}
'@

# The hover, pressed and focus samples are ordinary Fluent buttons given the
# theme's own colours for that state, so all states can be seen at once.
$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Reference - THEME" SizeToContent="WidthAndHeight" WindowStartupLocation="Manual"
        UseLayoutRounding="True" SnapsToDevicePixels="True">
  <Grid x:Name="Root" TextElement.FontFamily="Segoe UI Variable Text, Segoe UI" TextElement.FontSize="14"
        TextOptions.TextRenderingMode="Grayscale">
    <Grid.Resources>
      <ResourceDictionary>
        <ResourceDictionary.MergedDictionaries>
          <ResourceDictionary Source="pack://application:,,,/PresentationFramework.Fluent;component/Themes/Fluent.THEME.xaml"/>
        </ResourceDictionary.MergedDictionaries>
      </ResourceDictionary>
    </Grid.Resources>
    <Border Background="{DynamicResource SolidBackgroundFillColorBaseBrush}" Padding="24"
            TextElement.Foreground="{DynamicResource TextFillColorPrimaryBrush}">
      <StackPanel>
        <TextBlock x:Name="Warning" Visibility="Collapsed" Foreground="Red" FontWeight="Bold" Margin="0,0,0,16"/>
        <Grid>
          <Grid.ColumnDefinitions>
            <ColumnDefinition Width="90"/><ColumnDefinition Width="130"/><ColumnDefinition Width="130"/><ColumnDefinition Width="115"/>
          </Grid.ColumnDefinitions>
          <Grid.RowDefinitions>
            <RowDefinition Height="32"/><RowDefinition Height="52"/><RowDefinition Height="52"/><RowDefinition Height="52"/>
            <RowDefinition Height="52"/><RowDefinition Height="52"/><RowDefinition Height="52"/>
          </Grid.RowDefinitions>

          <TextBlock Grid.Column="1" Text="Standard"/>
          <TextBlock Grid.Column="2" Text="Accent"/>
          <TextBlock Grid.Column="3" Text="Classic"/>
          <TextBlock Grid.Row="1" VerticalAlignment="Center" Text="Normal"/>
          <TextBlock Grid.Row="2" VerticalAlignment="Center" Text="Hover"/>
          <TextBlock Grid.Row="3" VerticalAlignment="Center" Text="Pressed"/>
          <TextBlock Grid.Row="4" VerticalAlignment="Center" Text="Disabled"/>
          <TextBlock Grid.Row="5" VerticalAlignment="Center" Text="Focus"/>
          <TextBlock Grid.Row="6" VerticalAlignment="Center" Text="Live"/>

          <Button Grid.Row="1" Grid.Column="1" Content="Button" IsHitTestVisible="False" Focusable="False"/>
          <Button Grid.Row="2" Grid.Column="1" Content="Button" IsHitTestVisible="False" Focusable="False"
                  Background="{DynamicResource ButtonBackgroundPointerOver}"
                  Foreground="{DynamicResource ButtonForegroundPointerOver}"/>
          <Button Grid.Row="3" Grid.Column="1" Content="Button" IsHitTestVisible="False" Focusable="False"
                  Background="{DynamicResource ButtonBackgroundPressed}"
                  Foreground="{DynamicResource ButtonForegroundPressed}"
                  BorderBrush="{DynamicResource ButtonBorderBrushPressed}"/>
          <Button Grid.Row="4" Grid.Column="1" Content="Button" IsEnabled="False"/>
          <Grid Grid.Row="5" Grid.Column="1" HorizontalAlignment="Left" VerticalAlignment="Center" IsHitTestVisible="False">
            <Button Content="Button" Focusable="False"/>
            <Control Style="{DynamicResource DefaultControlFocusVisualStyle}" Focusable="False"/>
          </Grid>
          <Button Grid.Row="6" Grid.Column="1" Content="Try me"/>

          <Button Grid.Row="1" Grid.Column="2" Content="Button" Style="{DynamicResource AccentButtonStyle}"
                  IsHitTestVisible="False" Focusable="False"/>
          <Button Grid.Row="2" Grid.Column="2" Content="Button" Style="{DynamicResource AccentButtonStyle}"
                  IsHitTestVisible="False" Focusable="False"
                  Background="{DynamicResource AccentButtonBackgroundPointerOver}"/>
          <Button Grid.Row="3" Grid.Column="2" Content="Button" Style="{DynamicResource AccentButtonStyle}"
                  IsHitTestVisible="False" Focusable="False"
                  Background="{DynamicResource AccentButtonBackgroundPressed}"
                  Foreground="{DynamicResource AccentButtonForegroundPressed}"
                  BorderBrush="{DynamicResource AccentButtonBorderBrushPressed}"/>
          <Button Grid.Row="4" Grid.Column="2" Content="Button" Style="{DynamicResource AccentButtonStyle}"
                  IsHitTestVisible="False" Focusable="False"
                  Background="{DynamicResource AccentFillColorDisabledBrush}"
                  Foreground="{DynamicResource TextOnAccentFillColorDisabledBrush}"
                  BorderBrush="Transparent"/>
          <Grid Grid.Row="5" Grid.Column="2" HorizontalAlignment="Left" VerticalAlignment="Center" IsHitTestVisible="False">
            <Button Content="Button" Style="{DynamicResource AccentButtonStyle}" Focusable="False"/>
            <Control Style="{DynamicResource DefaultControlFocusVisualStyle}" Focusable="False"/>
          </Grid>
          <Button Grid.Row="6" Grid.Column="2" Content="Try me" Style="{DynamicResource AccentButtonStyle}"/>

          <StackPanel x:Name="Classic" Grid.Row="1" Grid.RowSpan="5" Grid.Column="3"/>
        </Grid>

        <TextBlock Margin="0,16,0,8" Text="Sizes"/>
        <StackPanel Orientation="Horizontal" IsHitTestVisible="False">
          <Button Content="OK" Margin="0,0,16,0" Focusable="False"/>
          <Button Content="Cancel" Margin="0,0,16,0" Focusable="False"/>
          <Button Content="A longer button label" Focusable="False"/>
        </StackPanel>

        <TextBlock Margin="0,24,0,8" Text="Text and surfaces"/>
        <StackPanel Orientation="Horizontal">
          <TextBlock Margin="0,0,16,0" Text="Primary"/>
          <TextBlock Margin="0,0,16,0" Text="Secondary" Foreground="{DynamicResource TextFillColorSecondaryBrush}"/>
          <TextBlock Text="Disabled" Foreground="{DynamicResource TextFillColorDisabledBrush}"/>
        </StackPanel>
        <StackPanel Orientation="Horizontal" Margin="0,12,0,0">
          <Border Width="100" Height="48" Margin="0,0,16,0" Background="{DynamicResource LayerFillColorDefaultBrush}">
            <TextBlock Text="Layer" HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Border>
          <Border Width="100" Height="48" CornerRadius="4" BorderThickness="1"
                  Background="{DynamicResource CardBackgroundFillColorDefaultBrush}"
                  BorderBrush="{DynamicResource CardStrokeColorDefaultBrush}">
            <TextBlock Text="Card" HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Border>
        </StackPanel>

        <Rectangle Width="100" Height="4" Margin="0,24,0,8" HorizontalAlignment="Left"
                   Fill="{DynamicResource TextFillColorPrimaryBrush}"/>
        <TextBlock x:Name="Details" FontSize="12" Text="The bar above is 100 pixels wide."/>
      </StackPanel>
    </Border>
  </Grid>
</Window>
'@

# Buttons drawn by Windows' own visual styles, as in Registry Editor dialogs.
function Add-ClassicButtons($panel, [bool]$dark) {
    $class = $dark ? 'DarkMode_Explorer::Button' : 'Button'
    $surface = $dark ? [Drawing.Color]::FromArgb(32, 32, 32) : [Drawing.Color]::FromArgb(240, 240, 240)
    $fallbackText = $dark ? [Drawing.Color]::White : [Drawing.Color]::Black
    $flags = [Windows.Forms.TextFormatFlags]'HorizontalCenter, VerticalCenter, SingleLine'
    $font = [Drawing.Font]::new('Segoe UI', 9)

    # Normal, hover, pressed, disabled, default (the dialog's main button).
    foreach ($state in 1, 2, 3, 4, 5) {
        $bitmap = [Drawing.Bitmap]::new(99, 52)
        $graphics = [Drawing.Graphics]::FromImage($bitmap)
        $graphics.Clear($surface)
        $hdc = $graphics.GetHdc()
        try { $text = [ReferenceNative]::DrawButton($class, $hdc, $state, 12, 14, 75, 23) }
        finally { $graphics.ReleaseHdc($hdc) }
        if ($text -ne -2) {
            $color = $text -eq -1 ? $fallbackText : [Drawing.ColorTranslator]::FromWin32($text)
            $label = $state -eq 5 ? 'Default' : 'Button'
            $bounds = [Drawing.Rectangle]::new(12, 14, 75, 23)
            [Windows.Forms.TextRenderer]::DrawText($graphics, $label, $font, $bounds, $color, $flags)
        }
        $graphics.Dispose()

        $handle = $bitmap.GetHbitmap()
        $source = [Windows.Interop.Imaging]::CreateBitmapSourceFromHBitmap(
            $handle, [IntPtr]::Zero, [Windows.Int32Rect]::Empty,
            [Windows.Media.Imaging.BitmapSizeOptions]::FromEmptyOptions())
        [void][ReferenceNative]::DeleteObject($handle)
        $bitmap.Dispose()

        $image = [Windows.Controls.Image]::new()
        $image.Source = $source
        $image.Width = 99
        $image.Height = 52
        $image.HorizontalAlignment = 'Left'
        [void]$panel.Children.Add($image)
    }
}

function New-ReferenceWindow([string]$theme) {
    $dark = $theme -eq 'Dark'
    $window = [Windows.Markup.XamlReader]::Parse($xaml.Replace('THEME', $theme))
    $handle = [Windows.Interop.WindowInteropHelper]::new($window).EnsureHandle()
    [ReferenceNative]::SetDarkTitleBar($handle, $dark)

    try { Add-ClassicButtons $window.FindName('Classic') $dark }
    catch { Write-Warning "Classic $theme buttons could not be drawn: $_" }

    $scale = [Windows.Media.VisualTreeHelper]::GetDpi($window).DpiScaleX * [ReferenceNative]::BitmapScale()
    $percent = [Math]::Round($scale * 100)
    $accent = $dark ? [Windows.SystemColors]::AccentColorLight2 : [Windows.SystemColors]::AccentColorDark1
    $build = [Environment]::OSVersion.Version.Build
    $window.FindName('Details').Text =
        "The bar above is 100 pixels wide.`nScale $percent%   Accent $accent   Build $build"
    if ($percent -ne 100) {
        $warning = $window.FindName('Warning')
        $warning.Text = "Display scale is $percent%. Set it to 100% and run this again."
        $warning.Visibility = 'Visible'
    }
    $window
}

# Creating the application object also registers the pack:// addresses used above.
$app = [Windows.Application]::Current ?? [Windows.Application]::new()
$app.ShutdownMode = 'OnLastWindowClose'
[Windows.Forms.Application]::EnableVisualStyles()

$light = New-ReferenceWindow 'Light'
$dark = New-ReferenceWindow 'Dark'

$area = [Windows.SystemParameters]::WorkArea
$light.Left = $area.Left + 24
$light.Top = $area.Top + 24
$light.Show()
$dark.Left = [Math]::Max($area.Left, [Math]::Min($light.Left + $light.ActualWidth + 24, $area.Right - $light.ActualWidth))
$dark.Top = $light.Top
$dark.Show()

Write-Host 'Take one screenshot with the dark window active, then click the light window and take another.'
[void]$app.Run()
