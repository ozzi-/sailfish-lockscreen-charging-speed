Name:       charging-speed
Summary:    Show live charging wattage on the Sailfish lockscreen/battery indicator
Version:    1.0.0
Release:    1
Group:      System/System Control
License:    BSD-3-Clause
URL:        https://github.com/your-namespace/charging-speed
Source0:    %{name}-%{version}.tar.gz
BuildArch:  noarch
Requires:   patchmanager >= 2.0

%description
Patchmanager patch that appends the live charging speed (Wattage, or Charging/Fast)
to the battery indicator on the Sailfish OS lockscreen and status bar while a charger
is connected. Reads battery current (averaged) and voltage from sysfs only while
charging and at a low frequency, so it uses almost no CPU.

After installing, open Settings -> Patchmanager -> "Lockscreen charging speed" and tap
Apply to activate (this restarts Lipstick / the home screen).

%prep
%setup -q -c %{name}-%{version}

%install
mkdir -p %{buildroot}%{_datadir}/patchmanager/patches/%{name}
install -m 0644 %{_sourcedir}/patch.json \
    %{_sourcedir}/unified_diff.patch \
    %{_sourcedir}/main.qml \
    %{buildroot}%{_datadir}/patchmanager/patches/%{name}/

%files
%dir %{_datadir}/patchmanager/patches/%{name}
%{_datadir}/patchmanager/patches/%{name}/patch.json
%{_datadir}/patchmanager/patches/%{name}/unified_diff.patch
%{_datadir}/patchmanager/patches/%{name}/main.qml

%changelog
* Tue Dec 09 2026 ozzi <ozzi@localhost> - 1.0.0-1
- Initial release
