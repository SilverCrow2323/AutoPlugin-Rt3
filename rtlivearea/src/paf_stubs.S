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
	.section .vitalink.fstubs.ScePafWidget,"ax",%progbits
	paf_stub _ZNK3paf2ui6Widget8GetChildEi, 0x073F8C68, 0xB8CA08DA
	paf_stub _ZN3paf2ui6Widget8FindAnimEi, 0x073F8C68, 0x31025E5E
	paf_stub _ZN3paf2ui6Widget7SetSizeERKNS_4math2v4EPNS_5TimerEiifPFvS7_PNS0_12AnimListenerEPvSA_SA_ESA_, 0x073F8C68, 0x046AA07D
	paf_stub _ZN3paf2ui6Widget6SetPosERKNS_4math2v4EPNS_5TimerEiifPFvS7_PNS0_12AnimListenerEPvSA_SA_ESA_, 0x073F8C68, 0xE29AB31F
	paf_stub _ZN3paf2ui6Widget8SetScaleERKNS_4math2v4EPNS_5TimerEiifPFvS7_PNS0_12AnimListenerEPvSA_SA_ESA_, 0x073F8C68, 0xEE467CF8
	paf_stub _ZN3paf2ui6Widget12SetMetaAlphaEfPNS_5TimerEiifPFvS3_PNS0_12AnimListenerEPvS6_S6_ES6_, 0x073F8C68, 0x543F0959
	paf_stub _ZN3paf2ui6Widget8SetColorERKNS_4math2v4EPNS_5TimerEiifPFvS7_PNS0_12AnimListenerEPvSA_SA_ESA_, 0x073F8C68, 0x627CDA4E
	.section .note.GNU-stack,"",%progbits
