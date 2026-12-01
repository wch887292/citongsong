# 规则：release 构建暂未启用混淆（isMinifyEnabled=false），后续启用时在此补充
# Media3 序列化相关保留
-keep class androidx.media3.** { *; }
# kotlinx.serialization
-keepattributes *Annotation*, InnerClasses
-dontnote kotlinx.serialization.**