/* Weak imports of the Paf functions in glue.cpp. NIDs: ScePaf-RE. Paf loads after *main plugins. */
	.arch armv7a

	.macro paf_stub symbol, library_nid, function_nid
	.align 4
	.global \symbol
	.type \symbol, %function
\symbol:
	.word 0x00000008
	.word \library_nid
	.word \function_nid
	.align 4
	.endm

	.section .vitalink.fstubs.ScePafCommon,"ax",%progbits
	paf_stub _ZN3paf6common18MainThreadCallList8RegisterEPFvPvES2_, 0x3C1965CD, 0x6735B503
	paf_stub _ZN3paf6common18MainThreadCallList10UnregisterEPFvPvES2_, 0x3C1965CD, 0x4A8115D5
	.section .vitalink.fstubs.ScePafToplevel,"ax",%progbits
	paf_stub _ZN3paf6Plugin4FindEPKc, 0x4D9A9DD0, 0x004D98CC
	paf_stub _ZN3paf6Plugin12CreateWidgetEPNS_2ui6WidgetEPKcRKNS_7IDParamES8_, 0x4D9A9DD0, 0x923F763A
	paf_stub _ZN3paf6Plugin9InitParamC1Ev, 0x4D9A9DD0, 0x400F84CE
	paf_stub _ZN3paf6Plugin8LoadSyncERKNS0_9InitParamEPFvPS0_Ei, 0x4D9A9DD0, 0xBE479650
	paf_stub _ZN3paf6Plugin13PageOpenParamC1Ev, 0x4D9A9DD0, 0x34FE1331
	paf_stub _ZN3paf6Plugin8PageOpenERKNS_7IDParamERKNS0_13PageOpenParamE, 0x4D9A9DD0, 0x30B442D9
	.section .vitalink.fstubs.ScePafGraphics,"ax",%progbits
	paf_stub _ZN3paf5graph7Surface4LoadEPNS0_11SurfacePoolENS_6common9SharedPtrINS_4FileEEEPNS1_10LoadOptionE, 0xA070D6A7, 0xB228A257
	paf_stub _ZN3paf5graph7Surface6AddRefEv, 0xA070D6A7, 0x29FC820B
	paf_stub _ZN3paf5graph11SurfacePoolC1EPviPKcPKNS_6memory13HeapAllocator6OptionENS1_10MemoryTypeE, 0xA070D6A7, 0xEEC40427
	paf_stub _ZN3paf5graph7Surface7ReleaseEv, 0xA070D6A7, 0x9FAF51CF
	paf_stub _ZN3paf5gutil21GetDefaultSurfacePoolEv, 0xA070D6A7, 0xCDE30B64
	.section .vitalink.fstubs.ScePafMisc,"ax",%progbits
	paf_stub _ZN3paf11inputdevice3pad16SetDeviceHandlerEPFvPNS1_4DataEE, 0x3D643CE8, 0x7F98B644
	paf_stub _ZN3paf7MemFile4OpenEPKvjPi, 0x3D643CE8, 0x19FE55A8
	.section .vitalink.fstubs.ScePafWidget,"ax",%progbits
	paf_stub _ZN3paf2ui6Widget4ShowEPNS_5TimerEifPFvS3_PNS0_12AnimListenerEPvS6_S6_E, 0x073F8C68, 0xFF5BC957
	paf_stub _ZN3paf2ui6Widget4HideEPNS_5TimerEifPFvS3_PNS0_12AnimListenerEPvS6_S6_E, 0x073F8C68, 0x4588699E
	paf_stub _ZNK3paf2ui6Widget8GetChildEi, 0x073F8C68, 0xB8CA08DA
	paf_stub _ZN3paf2ui6Widget8FindAnimEi, 0x073F8C68, 0x31025E5E
	paf_stub _ZN3paf2ui6Widget7SetSizeERKNS_4math2v4EPNS_5TimerEiifPFvS7_PNS0_12AnimListenerEPvSA_SA_ESA_, 0x073F8C68, 0x046AA07D
	paf_stub _ZN3paf2ui6Widget6SetPosERKNS_4math2v4EPNS_5TimerEiifPFvS7_PNS0_12AnimListenerEPvSA_SA_ESA_, 0x073F8C68, 0xE29AB31F
	paf_stub _ZN3paf2ui6Widget8SetScaleERKNS_4math2v4EPNS_5TimerEiifPFvS7_PNS0_12AnimListenerEPvSA_SA_ESA_, 0x073F8C68, 0xEE467CF8
	paf_stub _ZN3paf2ui6Widget6SetRotERKNS_4math2v4EiPNS_5TimerEiifPFvS7_PNS0_12AnimListenerEPvSA_SA_ESA_, 0x073F8C68, 0xF50BF15B
	paf_stub _ZN3paf2ui6Widget12SetMetaAlphaEfPNS_5TimerEiifPFvS3_PNS0_12AnimListenerEPvS6_S6_ES6_, 0x073F8C68, 0x543F0959
	paf_stub _ZN3paf2ui6Widget8SetColorERKNS_4math2v4EPNS_5TimerEiifPFvS7_PNS0_12AnimListenerEPvSA_SA_ESA_, 0x073F8C68, 0x627CDA4E
	paf_stub _ZN3paf2ui5Plane10SetTextureERKNS_13intrusive_ptrINS_5graph7SurfaceEEEij, 0x073F8C68, 0x440A9334
	paf_stub _ZN3paf2ui4Text17SetStyleAttributeENS_5graph18TextStyleAttributeEjji, 0x073F8C68, 0x56739225
	paf_stub _ZN3paf2ui4Text18SetLayoutAttributeENS_5graph19TextLayoutAttributeEb, 0x073F8C68, 0x88AAD8BC
	.section .vitalink.fstubs.ScePafStdc,"ax",%progbits
	paf_stub _ZdlPv, 0xA7D28DAE, 0x1B77082E
	paf_stub _Znwj, 0xA7D28DAE, 0xFC5CD359
	.section .vitalink.fstubs.SceGxm,"ax",%progbits
	paf_stub sceGxmMapMemory, 0xF76B66BD, 0xC61E34FC
	.section .note.GNU-stack,"",%progbits
