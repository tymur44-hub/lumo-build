package ru.volshebnymir.lumo.ui
import androidx.compose.animation.*
import androidx.compose.animation.core.*
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import ru.volshebnymir.lumo.core.AndroidUpdater
@Composable
fun AndroidUpdateBanner(modifier:Modifier=Modifier){
    val ctx=LocalContext.current;val p=P;val state=AndroidUpdater.state;val build=AndroidUpdater.latestBuild
    var hidden by remember(build){mutableStateOf(false)}
    var details by remember(build){mutableStateOf(false)}
    val busy=state=="downloading"||state=="installing"
    AnimatedVisibility((AndroidUpdater.available||state=="error")&&(!hidden||busy),modifier,enter=slideInVertically{ -it }+scaleIn(initialScale=.84f)+fadeIn(),exit=slideOutVertically{-it}+fadeOut()){
        Column(Modifier.fillMaxWidth().padding(9.dp).glassChip(RoundedCornerShape(24.dp)).background(p.panel.copy(alpha=.96f),RoundedCornerShape(24.dp)).animateContentSize().padding(13.dp)){
            Row(verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(10.dp)){
                Box(Modifier.size(46.dp).clip(RoundedCornerShape(15.dp)).background(p.accent),contentAlignment=Alignment.Center){Icon(Icons.Filled.SystemUpdate,null,tint=Color.White,modifier=Modifier.size(25.dp))}
                Column(Modifier.weight(1f)){Text(when(state){"downloading"->"Загрузка обновления";"installing"->"Открываем установщик";"error"->"Не удалось обновить Lumo";"waiting_permission"->"Разрешите установку";else->"Доступно обновление"},color=p.text,fontWeight=FontWeight.Bold,fontSize=15.sp);Text("Lumo Flow · сборка "+build,color=p.muted,fontSize=12.sp)}
                RoundIcon(Icons.Filled.Close,32.dp){hidden=true;details=false}
            }
            if(details){Text("Новая версия установится поверх текущей. Ваш аккаунт и переписки сохраняются.",color=p.muted,fontSize=13.sp,modifier=Modifier.padding(vertical=10.dp));Text("Размер: "+(AndroidUpdater.latestSize/1048576)+" МБ",color=p.muted,fontSize=12.sp)}
            if(state=="downloading"){val progress by animateFloatAsState(AndroidUpdater.progress,label="update");LinearProgressIndicator(progress={progress.coerceIn(0f,1f)},modifier=Modifier.fillMaxWidth().padding(top=10.dp),color=p.a1);Text("${(progress*100).toInt()}%",color=p.text,fontSize=12.sp)}
            if(!busy)Row(Modifier.fillMaxWidth().padding(top=10.dp),horizontalArrangement=Arrangement.spacedBy(8.dp)){
                Box(Modifier.weight(1f).height(42.dp).glassChip(RoundedCornerShape(16.dp)).bouncy{details=!details},contentAlignment=Alignment.Center){Text(if(details)"Свернуть" else "Подробнее",color=p.text,fontSize=13.sp)}
                Box(Modifier.weight(1f).height(42.dp).clip(RoundedCornerShape(16.dp)).background(p.accent).bouncy{AndroidUpdater.install(ctx)},contentAlignment=Alignment.Center){Text(if(state=="error")"Повторить" else if(state=="waiting_permission")"Продолжить" else "Обновить",color=Color.White,fontWeight=FontWeight.SemiBold,fontSize=13.sp)}
            }
        }
    }
}
