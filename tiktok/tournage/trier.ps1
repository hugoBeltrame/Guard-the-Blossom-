param([string]$source,[string]$sortie)
# Trie les captures de film.ps1 grace au code-barres : une image par numero, bande centrale 16:9. Rien n'est compile.
Add-Type -AssemblyName System.Drawing
$codec=[Drawing.Imaging.ImageCodecInfo]::GetImageEncoders()|?{$_.MimeType -eq 'image/jpeg'}
$ep=New-Object Drawing.Imaging.EncoderParameters 1
$ep.Param[0]=New-Object Drawing.Imaging.EncoderParameter ([Drawing.Imaging.Encoder]::Quality),([long]95)
function Test-Pres($p,$r,$g,$b){[math]::Abs($p.R-$r)-lt 60 -and [math]::Abs($p.G-$g)-lt 60 -and [math]::Abs($p.B-$b)-lt 60}
$garde=@{};$vues=@{};$sans=0
foreach($f in Get-ChildItem $source -Filter *.jpg | sort Name){
 $b=[Drawing.Bitmap]::FromFile($f.FullName)
 try{
  $H=$b.Height;$v=0;$pair=0;$ok=$true
  if(-not(Test-Pres $b.GetPixel(10,[int](0.5*$H/22)) 255 0 255) -or -not(Test-Pres $b.GetPixel(10,[int](21.5*$H/22)) 0 255 0)){$sans++;continue}
  $s=0;$n=0
  for($i=1;$i -le 20;$i++){
   $bit=[int]($b.GetPixel(10,[int](($i+0.5)*$H/22)).G -gt 128)
   if($i -le 7){$s+=$bit*[math]::Pow(2,$i-1);$pair=$pair -bxor $bit}elseif($i -le 19){$n+=$bit*[math]::Pow(2,$i-8);$pair=$pair -bxor $bit}elseif($bit -ne $pair){$ok=$false}
  }
  if(-not $ok -or $n -eq 0){$sans++;continue}
  $k='{0:00}/{1:0000}' -f [int]$s,[int]$n
  $garde[$k]=$f.FullName;$vues[$k]=1+$vues[$k]
 }finally{$b.Dispose()}
}
foreach($k in $garde.Keys){
 $d=Join-Path $sortie $k.Split('/')[0];[void][IO.Directory]::CreateDirectory($d)
 $b=[Drawing.Bitmap]::FromFile($garde[$k])
 $h=$b.Height-($b.Height%2);$l=[math]::Floor($h*16/9);$l-=$l%2
 $c=$b.Clone((New-Object Drawing.Rectangle ([int](($b.Width-$l)/2)),0,$l,$h),[Drawing.Imaging.PixelFormat]::Format24bppRgb)
 $c.Save((Join-Path $d ($k.Split('/')[1]+'.jpg')),$codec,$ep);$c.Dispose();$b.Dispose()
}
$o=@("captures sans numero utile : $sans")
foreach($g in $garde.Keys|group {$_.Split('/')[0]}|sort Name){
 $nn=$g.Group|%{[int]$_.Split('/')[1]};$m=($nn|measure -Max).Maximum;$q=$g.Group|%{$vues[$_]}
 $o+="scene $($g.Name) : $($g.Count) images, $($m-$g.Count) manquantes, vues min $(($q|measure -Min).Minimum) moy $([math]::Round(($q|measure -Average).Average,1)), vues une seule fois $(@($q|?{$_ -eq 1}).Count)"}
$o|Set-Content (Join-Path $sortie 'bilan.txt') -Encoding utf8;$o
