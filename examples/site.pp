file { '/etc/kitchen-openvox':
  ensure  => file,
  content => "Managed by OpenVox\n",
  mode    => '0644',
}
