# OBS Virtual Camera Renamer
# Created by Dush

Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public class Win32 {
    [DllImport("Gdi32.dll", EntryPoint = "CreateRoundRectRgn")]
    public static extern IntPtr CreateRoundRectRgn(int nLeftRect, int nTopRect, int nRightRect, int nBottomRect, int nWidthEllipse, int nHeightEllipse);

    [DllImport("user32.dll")]
    public static extern int SendMessage(IntPtr hWnd, int Msg, int wParam, int lParam);

    [DllImport("user32.dll")]
    public static extern bool ReleaseCapture();
}
"@

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# Theme Colors
$global:bgColor = [System.Drawing.ColorTranslator]::FromHtml("#0C1D1F") 
$global:panelColor = [System.Drawing.ColorTranslator]::FromHtml("#243B3B") 
$global:greenBtn = [System.Drawing.ColorTranslator]::FromHtml("#38C968") 
$global:darkBtn = [System.Drawing.ColorTranslator]::FromHtml("#3F3B3B") 
$global:footerBtn = [System.Drawing.ColorTranslator]::FromHtml("#2A3C3C") 
$global:textColor = [System.Drawing.Color]::White
$global:mutedText = [System.Drawing.ColorTranslator]::FromHtml("#7A8B8B")

# Helper function to create rounded custom buttons (using Label to prevent focus rectangle)
function Create-RoundButton {
    param($Text, $LocX, $LocY, $Width, $Height, $BgCol)
    $btn = New-Object System.Windows.Forms.Label
    $btn.Text = $Text
    $btn.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter
    $btn.Location = New-Object System.Drawing.Point($LocX, $LocY)
    $btn.Size = New-Object System.Drawing.Size($Width, $Height)
    $btn.BackColor = $BgCol
    $btn.ForeColor = $global:textColor
    $btn.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
    $btn.Cursor = [System.Windows.Forms.Cursors]::Hand
    $btn.Region = [System.Drawing.Region]::FromHrgn([Win32]::CreateRoundRectRgn(0, 0, $btn.Width, $btn.Height, 15, 15))
    return $btn
}

# Custom Message Box UI
function Show-CustomMessage {
    param([string]$Title, [string]$Message, [bool]$IsError = $false)
    $msgForm = New-Object System.Windows.Forms.Form
    $msgForm.Size = New-Object System.Drawing.Size(350, 140) 
    $msgForm.StartPosition = "CenterScreen"
    $msgForm.FormBorderStyle = 'None'
    $msgForm.BackColor = $global:bgColor
    $msgForm.Opacity = 0.96
    $msgForm.Region = [System.Drawing.Region]::FromHrgn([Win32]::CreateRoundRectRgn(0, 0, $msgForm.Width, $msgForm.Height, 20, 20))
    
    $msgDrag = {
        if ($_.Button -eq 'Left') {
            [Win32]::ReleaseCapture()
            [Win32]::SendMessage($msgForm.Handle, 0xA1, 0x2, 0)
        }
    }
    $msgForm.Add_MouseDown($msgDrag)
    
    $lblMsgTitle = New-Object System.Windows.Forms.Label
    $lblMsgTitle.Text = $Title
    $lblMsgTitle.Location = New-Object System.Drawing.Point(20, 15)
    $lblMsgTitle.Size = New-Object System.Drawing.Size(300, 25)
    $lblMsgTitle.Font = New-Object System.Drawing.Font("Segoe UI", 12, [System.Drawing.FontStyle]::Bold)
    $lblMsgTitle.ForeColor = $global:textColor
    $lblMsgTitle.Add_MouseDown($msgDrag)
    $msgForm.Controls.Add($lblMsgTitle)
    
    $lblMsgText = New-Object System.Windows.Forms.Label
    $lblMsgText.Text = $Message
    $lblMsgText.Location = New-Object System.Drawing.Point(20, 45)
    $lblMsgText.Size = New-Object System.Drawing.Size(310, 40)
    $lblMsgText.Font = New-Object System.Drawing.Font("Segoe UI", 10)
    $lblMsgText.ForeColor = $global:mutedText
    $msgForm.Controls.Add($lblMsgText)
    
    $btnColor = if ($IsError) { [System.Drawing.ColorTranslator]::FromHtml("#C93838") } else { $global:greenBtn }
    
    $btnOk = Create-RoundButton -Text "OK" -LocX 125 -LocY 90 -Width 100 -Height 35 -BgCol $btnColor 
    $btnOk.Add_Click({ $msgForm.Close() })
    $msgForm.Controls.Add($btnOk)
    
    [void]$msgForm.ShowDialog()
}

# Registry Update Function
function Update-Registry {
    param([string]$NewName)
    try {
        $path1 = "HKLM:\SOFTWARE\WOW6432Node\Classes\CLSID\{860BB310-5D01-11d0-BD3B-00A0C911CE86}\Instance\{A3FCE0F5-3493-419F-958A-ABA1250EC20B}"
        $path2 = "HKLM:\SOFTWARE\Classes\CLSID\{860BB310-5D01-11d0-BD3B-00A0C911CE86}\Instance\{A3FCE0F5-3493-419F-958A-ABA1250EC20B}"
        
        Set-ItemProperty -Path $path1 -Name "FriendlyName" -Value $NewName -ErrorAction Stop
        Set-ItemProperty -Path $path2 -Name "FriendlyName" -Value $NewName -ErrorAction Stop
        
        Show-CustomMessage -Title "Success" -Message "Camera renamed to:`n$NewName"
    } catch {
        Show-CustomMessage -Title "Error" -Message "Failed to rename.`n$($_.Exception.Message)" -IsError $true
    }
}

# --------- Main Form ---------
$form = New-Object System.Windows.Forms.Form
$form.Size = New-Object System.Drawing.Size(480, 275) 
$form.StartPosition = "CenterScreen"
$form.FormBorderStyle = 'None' 
$form.BackColor = $global:bgColor
$form.Opacity = 0.96 
$form.Region = [System.Drawing.Region]::FromHrgn([Win32]::CreateRoundRectRgn(0, 0, $form.Width, $form.Height, 25, 25))

$dragAction = {
    if ($_.Button -eq 'Left') {
        [Win32]::ReleaseCapture()
        [Win32]::SendMessage($form.Handle, 0xA1, 0x2, 0)
    }
}
$form.Add_MouseDown($dragAction)

$title = New-Object System.Windows.Forms.Label
$title.Text = "OBS Renamer"
$title.Location = New-Object System.Drawing.Point(20, 20)
$title.Size = New-Object System.Drawing.Size(200, 35)
$title.Font = New-Object System.Drawing.Font("Segoe UI", 16, [System.Drawing.FontStyle]::Bold)
$title.ForeColor = $global:textColor
$title.Add_MouseDown($dragAction)
$form.Controls.Add($title)

$btnMin = New-Object System.Windows.Forms.Label
$btnMin.Text = "-"
$btnMin.Location = New-Object System.Drawing.Point(415, 23)
$btnMin.Size = New-Object System.Drawing.Size(20, 20)
$btnMin.Font = New-Object System.Drawing.Font("Segoe UI", 12, [System.Drawing.FontStyle]::Bold)
$btnMin.ForeColor = $global:mutedText
$btnMin.Cursor = [System.Windows.Forms.Cursors]::Hand
$btnMin.Add_Click({ $form.WindowState = 'Minimized' })
$btnMin.add_MouseEnter({ $btnMin.ForeColor = $global:textColor })
$btnMin.add_MouseLeave({ $btnMin.ForeColor = $global:mutedText })
$form.Controls.Add($btnMin)

$btnClose = New-Object System.Windows.Forms.Label
$btnClose.Text = "X"
$btnClose.Location = New-Object System.Drawing.Point(445, 23)
$btnClose.Size = New-Object System.Drawing.Size(20, 20)
$btnClose.Font = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)
$btnClose.ForeColor = $global:mutedText
$btnClose.Cursor = [System.Windows.Forms.Cursors]::Hand
$btnClose.Add_Click({ $form.Close() })
$btnClose.add_MouseEnter({ $btnClose.ForeColor = [System.Drawing.Color]::Red })
$btnClose.add_MouseLeave({ $btnClose.ForeColor = $global:mutedText })
$form.Controls.Add($btnClose)

# Input Section
$inputLabel = New-Object System.Windows.Forms.Label
$inputLabel.Text = "Enter camera name:"
$inputLabel.Location = New-Object System.Drawing.Point(20, 68)
$inputLabel.Size = New-Object System.Drawing.Size(200, 25)
$inputLabel.Font = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)
$inputLabel.ForeColor = $global:mutedText
$form.Controls.Add($inputLabel)

$inputPanel = New-Object System.Windows.Forms.Panel
$inputPanel.Location = New-Object System.Drawing.Point(20, 93)
$inputPanel.Size = New-Object System.Drawing.Size(440, 45)
$inputPanel.BackColor = $global:panelColor
$inputPanel.Region = [System.Drawing.Region]::FromHrgn([Win32]::CreateRoundRectRgn(0, 0, $inputPanel.Width, $inputPanel.Height, 15, 15))
$form.Controls.Add($inputPanel)

$textBox = New-Object System.Windows.Forms.TextBox
$textBox.Location = New-Object System.Drawing.Point(15, 12)
$textBox.Size = New-Object System.Drawing.Size(410, 25) 
$textBox.Font = New-Object System.Drawing.Font("Segoe UI", 11)
$textBox.BackColor = $global:panelColor
$textBox.ForeColor = $global:textColor
$textBox.BorderStyle = 'None' 
$inputPanel.Controls.Add($textBox)

# Action Buttons
$btnSave = Create-RoundButton -Text "SAVE" -LocX 20 -LocY 155 -Width 210 -Height 45 -BgCol $global:greenBtn
$btnSave.Add_Click({
    if ([string]::IsNullOrWhiteSpace($textBox.Text)) {
        Show-CustomMessage -Title "Warning" -Message "Please enter a name first!" -IsError $true
    } else {
        Update-Registry -NewName $textBox.Text
    }
})
$form.Controls.Add($btnSave)

$btnDefault = Create-RoundButton -Text "DEFAULT" -LocX 250 -LocY 155 -Width 210 -Height 45 -BgCol $global:darkBtn
$btnDefault.Add_Click({
    $defaultName = "OBS Virtual Camera"
    Update-Registry -NewName $defaultName
    $textBox.Text = $defaultName
})
$form.Controls.Add($btnDefault)

# Footer Section
$divider = New-Object System.Windows.Forms.Label
$divider.BackColor = [System.Drawing.ColorTranslator]::FromHtml("#1A2F33")
$divider.Location = New-Object System.Drawing.Point(20, 220)
$divider.Size = New-Object System.Drawing.Size(440, 2)
$form.Controls.Add($divider)

$lblCredit = New-Object System.Windows.Forms.Label
$lblCredit.Text = "Made by Dush"
$lblCredit.Location = New-Object System.Drawing.Point(20, 235)
$lblCredit.Size = New-Object System.Drawing.Size(150, 25)
$lblCredit.Font = New-Object System.Drawing.Font("Segoe UI", 10)
$lblCredit.ForeColor = $global:mutedText
$form.Controls.Add($lblCredit)

$btnDonate = Create-RoundButton -Text "Donate" -LocX 350 -LocY 228 -Width 110 -Height 35 -BgCol $global:footerBtn
$btnDonate.Add_Click({
    Start-Process "https://paypal.me/Dush733"
})
$form.Controls.Add($btnDonate)

$form.ActiveControl = $textBox

[void]$form.ShowDialog()