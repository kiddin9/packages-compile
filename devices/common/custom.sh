#!/bin/bash

shopt -s extglob

sed -i '$a src-git kiddin9 https://github.com/kiddin9/op-packages.git;main' feeds.conf.default
sed -i "/telephony/d" feeds.conf.default
sed -i "/routing/d" feeds.conf.default
sed -i -E "s#git\.openwrt\.org/(openwrt|feed|project)#github.com/openwrt#" feeds.conf.default
sed -i '/	refresh_config();/d' scripts/feeds

./scripts/feeds update -a

rm -rf feeds/kiddin9/{diy,mt-drivers,shortcut-fe,luci-app-mtwifi,base-files,\
dnsmasq,wifi-scripts,ppp,curl,\
nftables,fstools,wireless-regdb,libnftnl}
rm -rf feeds/packages/libs/libcups

mv -f feeds/kiddin9/{rust-bindgen,go-rice,gn}  feeds/packages/devel/

sed -i "s/GO_DEFAULT_VERSION:=1.26/GO_DEFAULT_VERSION:=1.27/" feeds/packages/lang/golang/golang-values.mk

for ipk in $(find feeds/kiddin9/* -maxdepth 0 -type d);
do
	[[ "$(grep "KernelPackage" "$ipk/Makefile")" && ! "$(grep "BuildPackage" "$ipk/Makefile")" ]] && rm -rf $ipk || true
done

#<<'COMMENT'
rm -Rf feeds/luci/{applications,collections,protocols,themes,libs,docs,contrib}
rm -Rf feeds/luci/modules/!(luci-base)
rm -Rf feeds/packages/{admin,fonts,kernel,mail}
rm -Rf feeds/packages/sound/!(shine)
rm -Rf feeds/packages/multimedia/!(gstreamer1)
rm -Rf feeds/packages/net/!(mosquitto|curl|unbound)
rm -Rf feeds/packages/lang/{php*,ruby,perl}
rm -Rf feeds/packages/libs/avahi
rm -Rf feeds/packages/utils/!(tar|xz|docker|dockerd|containerd|zstd|unzip|acl|lm-sensors|xxhash|runc|tini|attr|pcsc-lite)
rm -Rf feeds/base_root/package/boot/uboot-*
rm -Rf feeds/base_root/package/firmware
rm -Rf feeds/base_root/package/network/!(services|utils)
rm -Rf feeds/base_root/package/network/services/!(ppp)
rm -Rf feeds/base_root/package/system/!(opkg|ubus|uci|ca-certificates)
rm -Rf feeds/base_root/package/kernel/!(cryptodev-linux|bpf-headers|mac80211|linux)
#COMMENT

mv -f feeds/kiddin9/strongswan feeds/packages/net/

status=$(curl -H "Authorization: token $REPO_TOKEN" -s "https://api.github.com/repos/kiddin9/op-packages/actions/runs" | jq -r '.workflow_runs[0].status')
while [[ "$status" == "in_progress" || "$status" == "queued" ]];do
echo "wait 5s"
sleep 5
status=$(curl -H "Authorization: token $REPO_TOKEN" -s "https://api.github.com/repos/kiddin9/op-packages/actions/runs" | jq -r '.workflow_runs[0].status')
done

./scripts/feeds update -a
./scripts/feeds install -a -p kiddin9 -f
./scripts/feeds install -a

sed -i '/KERNEL_DEBUG_INFO_BTF/d' package/feeds/kiddin9/{dae,daed}/Makefile

sed -i 's/\(page\|e\)\?.acl_depends.*\?}//' `find package/feeds/kiddin9/luci-*/luasrc/controller/* -name "*.lua"`

sed -i "s#false; \\\#true; \\\#" include/download.mk

sed -i \
	-e "s/+\(luci\|luci-ssl\|uhttpd\)\( \|$\)/\2/" \
	-e "s/+nginx\( \|$\)/+nginx-ssl\1/" \
	-e 's/+python\( \|$\)/+python3/' \
	-e 's?../../lang?$(TOPDIR)/feeds/packages/lang?' \
	-e 's,$(STAGING_DIR_HOST)/bin/upx,upx,' \
	package/feeds/kiddin9/*/Makefile

cp -f devices/common/.config .config

sed -i '/WARNING: Makefile/d' scripts/package-metadata.pl


cp -f devices/common/po2lmo staging_dir/host/bin/po2lmo
chmod +x staging_dir/host/bin/po2lmo
if [ ! -x staging_dir/host/bin/ccache ] && command -v ccache >/dev/null 2>&1; then
	ln -sf "$(command -v ccache)" staging_dir/host/bin/ccache
fi
